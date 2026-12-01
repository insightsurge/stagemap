# The maps of the showcase app: a gallery of small ones, each adding one input or option to the one before, and one
# large one. app.R sources this file, and tests/testthat/test-showcase.R does too, so the data lives here and the app
# only draws it. Everything is made up (a bake sale, and the release of a small scheduling app) and runs offline.
# Every map is built by the package's own functions: stage_map(), add_links(), add_zones(), add_steps() and
# add_variants().

# A table written as text: the first line names the columns, the lines after it hold the rows, cells are separated by
# a bar, and an empty cell is left out (NA).
showcase_table <- function(text) {
  checkmate::assert_string(text, min.chars = 1L)
  utils::read.table(
    text = text,
    header = TRUE,
    sep = "|",
    quote = "",
    comment.char = "",
    na.strings = "",
    strip.white = TRUE,
    fill = TRUE,
    stringsAsFactors = FALSE
  )
}

# --- The gallery: a bake sale ------------------------------------------------------------------------------------

# Every column a card can have here; each step of the gallery picks the columns it shows.
bake_cards <- data.frame(
  id = c("recipe", "list", "buy", "bread", "buns", "label", "pack", "table", "sell", "count"),
  label = c(
    "Choose the recipes",
    "Write the shopping list",
    "Buy the ingredients",
    "Bake the bread",
    "Bake the buns",
    "Print the labels",
    "Pack the loaves",
    "Set up the table",
    "Sell",
    "Count the money"
  ),
  stage = c("plan", "plan", "make", "make", "make", "make", "make", "sell", "sell", "sell"),
  lane = c("kitchen", "shop", "shop", "kitchen", "kitchen", "stall", "stall", "stall", "stall", "shop"),
  sub = c("Ana", "Ana", "Ben", "Cho", "Cho", "Dev", "Dev", "Dev", "Eli", "Ben"),
  text = c(
    "Two recipes, *bread* and **buns**.",
    NA,
    "Flour, yeast, salt and sugar.",
    NA,
    NA,
    NA,
    "Eight loaves to a box.",
    NA,
    "Opens at ten.",
    NA
  ),
  tone = c("blue", NA, NA, NA, NA, NA, NA, NA, "teal", NA),
  milestone = c(NA, NA, NA, NA, NA, NA, NA, NA, TRUE, NA),
  status = c("done", "done", "running", "waiting", "waiting", "failed", "waiting", "waiting", "waiting", "blocked"),
  zone = c(NA, NA, NA, "taste", "taste", NA, NA, "stall", "stall", NA),
  variants = c(NA, NA, NA, NA, "full", "full", NA, NA, NA, NA),
  hidden = c(NA, NA, NA, NA, NA, TRUE, NA, NA, NA, NA),
  disabled = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, TRUE),
  reason = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, "Waiting for the till"),
  stringsAsFactors = FALSE
)
bake_stages <- data.frame(
  id = c("plan", "make", "sell"),
  label = c("Plan", "Make", "Sell"),
  kicker = c("Week 1", "Week 2", "Saturday"),
  text = c("What to bake, and what to buy.", "The kitchen is busy.", "The stall is open."),
  date = c("2026-06-01", "2026-06-02", "2026-06-03"),
  flag = c(NA, "Busy", NA),
  tone = c(NA, "warn", NA),
  stringsAsFactors = FALSE
)
bake_lanes <- data.frame(
  id = c("kitchen", "shop", "stall"),
  label = c("Kitchen", "Shop", "Stall"),
  text = c("Where the baking happens.", "Buying and paying.", "Selling on the day.")
)
bake_links <- data.frame(
  from = c("recipe", "list", "buy", "buy", "bread", "buns", "label", "pack", "table", "sell", "recipe"),
  to = c("list", "buy", "bread", "buns", "pack", "pack", "pack", "table", "sell", "count", "label"),
  kind = c("hand", "hand", NA, NA, "check", "check", "tie", NA, NA, "pay", "note"),
  label = c(NA, NA, NA, NA, "Taste test", NA, NA, NA, NA, "Takings", NA),
  variants = c(NA, NA, NA, "full", NA, "full", "full", NA, NA, NA, "full"),
  stringsAsFactors = FALSE
)
bake_kinds <- data.frame(
  id = c("hand", "check", "tie", "note", "pay"),
  label = c("Handed over", "Needs a check", "Belongs together", "For information", "Money"),
  line = c("dashed", "dotted", "solid", "dashdot", "solid"),
  end = c("arrow", "ring", "none", "arrow", "arrow"),
  tone = c(NA, "warn", NA, "muted", "good"),
  quiet = c(NA, NA, NA, TRUE, NA),
  stringsAsFactors = FALSE
)
bake_zones <- data.frame(
  id = c("taste", "stall"),
  label = c("Taste first", "Two at the stall"),
  text = c("Nothing leaves the kitchen untasted.", "Never one person alone with the till."),
  note = c("Two people taste each batch before it is packed.", "The table and the sale are staffed by two people."),
  tone = c("orange", "good"),
  stringsAsFactors = FALSE
)
bake_steps <- data.frame(
  id = c("shopping", "baking", "sale"),
  label = c("The shopping is done", "The baking is done", "Sale day"),
  kicker = c("Week 1", "Week 2", "Saturday"),
  text = c("Everything on the list is in the kitchen.", "The loaves are packed.", "The boxes go to the stall."),
  stage = c("plan", "make", "sell"),
  stringsAsFactors = FALSE
)
bake_changes <- data.frame(
  step = c("shopping", "baking", "baking", "sale", "sale", "sale"),
  card = c("buy", "bread", "buns", "pack", "list", "count"),
  status = c("done", "done", "done", "done", NA, "running"),
  stage = c(NA, NA, NA, "sell", NA, NA),
  hidden = c(NA, NA, NA, NA, TRUE, NA),
  stringsAsFactors = FALSE
)
bake_variants <- data.frame(id = c("full", "small"), label = c("Full stall", "Small stall"))
bake_statuses <- data.frame(
  id = c("done", "blocked"),
  label = c("Finished", "Blocked"),
  tone = c(NA, "warn"),
  icon = c(NA, "lock"),
  stringsAsFactors = FALSE
)

# The four columns every map needs, from the bake sale's cards.
bake_basic <- bake_cards[c("id", "label", "stage", "lane")]

# A table with only the columns `keep`.
showcase_pick <- function(data, keep) {
  checkmate::assert_data_frame(data)
  checkmate::assert_subset(keep, names(data))
  data[keep]
}

# Many cards in one cell, with whole numbers as ids: an order form that feeds four ingredients, which all go into the
# mix, and a chain of steps that ends at the sale.
crowd_cards <- data.frame(
  id = 1:12,
  label = c("Order form", "Flour", "Yeast", "Salt", "Sugar", "Mix", "Knead", "Prove", "Bake", "Cool", "Pack", "Sell"),
  stage = c(1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3),
  lane = c(1, 2, 2, 2, 2, 1, 1, 1, 1, 1, 2, 2),
  status = c("done", "done", "done", "done", "done", "running", rep("waiting", 6))
)
crowd_stages <- data.frame(id = 1:3, label = c("Gather", "Make", "Finish"))
crowd_lanes <- data.frame(id = 1:2, label = c("Kitchen", "Shop"))
crowd_links <- data.frame(
  from = c(1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11),
  to = c(2, 3, 4, 5, 6, 6, 6, 6, 7, 8, 9, 10, 11, 12)
)

# The gallery: a list of steps, each `list(title, new, build)`. `new` says in a sentence what the step adds to the one
# before; `build()` gives the map.
showcase_gallery <- function() {
  list(
    list(
      title = "Cards only",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(cards = c("id", "label", "stage", "lane")),
      new = "Only `cards`. The stages and the lanes are taken from the cards' `stage` and `lane` columns.",
      build = function() stage_map(bake_basic)
    ),
    list(
      title = "Stages and lanes",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(
        arg = "title",
        stages = c("id", "label", "kicker", "text", "date", "flag", "tone"),
        lanes = c("id", "label", "text")
      ),
      new = paste(
        "Tables for `stages` and `lanes`, to give them labels and words of their own.",
        "A stage can have a `kicker`, a `text` for its side panel, a `date` and a `flag`; a lane has a `text`."
      ),
      build = function() {
        stage_map(
          bake_basic,
          showcase_pick(bake_stages, c("id", "label", "kicker", "text", "date", "flag", "tone")),
          showcase_pick(bake_lanes, c("id", "label", "text")),
          title = "A bake sale"
        )
      }
    ),
    list(
      title = "More on a card",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(cards = c("sub", "text", "tone", "milestone")),
      new = paste(
        "A card can have a `sub` line, a `text` read as Markdown, a `tone` and a `milestone`.",
        "Point at a card to read its details."
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "sub", "text", "tone", "milestone")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          title = "A bake sale"
        )
      }
    ),
    list(
      title = "Statuses",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(cards = "status", statuses = c("id", "label", "tone", "icon")),
      new = paste(
        "A `status` on each card: `done`, `running`, `waiting`, `failed` and `skipped` are built in.",
        "A `statuses` table gives your own words, and adds a status of your own, here `blocked`, with a tone and",
        "an icon.",
        "A named vector such as `c(done = \"Finished\")` gives words only (see the last step)."
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale"
        )
      }
    ),
    list(
      title = "Links and kinds",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(
        links = c("from", "to", "kind", "label"),
        kinds = c("id", "label", "line", "end", "tone", "quiet")
      ),
      new = paste(
        "`add_links()` joins cards. A `kinds` table gives each kind a `line` (solid, dashed, dotted or dashdot), an",
        "`end` (arrow, ring or none), a `tone` and `quiet` (faint until you point at it). A link can have a `label`."
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale"
        ) |>
          add_links(showcase_pick(bake_links, c("from", "to", "kind", "label")), kinds = bake_kinds)
      }
    ),
    list(
      title = "Zones",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(cards = "zone", zones = c("id", "label", "text", "note", "tone")),
      new = "`add_zones()` draws a labelled outline around cards. A card joins a zone through its `zone` column.",
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status", "zone")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale"
        ) |>
          add_links(showcase_pick(bake_links, c("from", "to", "kind", "label")), kinds = bake_kinds) |>
          add_zones(bake_zones)
      }
    ),
    list(
      title = "Steps and the player",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(
        steps = c("id", "label", "kicker", "text", "stage"),
        changes = c("step", "card", "status", "stage", "hidden"),
        stages = c("file", "code", "code_lines")
      ),
      new = paste(
        "`add_steps()` brings the step player. `changes` says what each step does to a card: a new status, a move to",
        "another stage, or hiding it. `intro` is the caption before the first step. A stage can show a file's `code`,",
        "with `code_lines` marked."
      ),
      build = function() {
        stages <- showcase_pick(bake_stages, c("id", "label"))
        stages$file <- c("shopping-list.txt", NA, NA)
        stages$code <- c("flour\nyeast\nsalt\nsugar", NA, NA)
        stages$code_lines <- c("2-3", NA, NA)
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status")),
          stages,
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale"
        ) |>
          add_links(showcase_pick(bake_links, c("from", "to", "kind", "label")), kinds = bake_kinds) |>
          add_steps(bake_steps, changes = bake_changes, intro = "How the sale comes together")
      }
    ),
    list(
      title = "Variants and the levels layout",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(
        arg = c("layout", "target", "variant"),
        cards = "variants",
        links = "variants",
        variants = c("id", "label")
      ),
      new = paste(
        "`add_variants()` names versions of the map. A card's `variants` column says which versions it is in",
        "(empty: all of them); a link has one too. The versions show in the levels layout (experimental):",
        "`layout = \"levels\"` flows each lane into one card, the `target`, and `variant` is the version it starts on.",
        "The grid draws every card whatever its variants."
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status", "variants")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale",
          layout = "levels",
          target = "sell",
          variant = "full"
        ) |>
          add_links(showcase_pick(bake_links, c("from", "to", "kind", "variants")), kinds = bake_kinds) |>
          add_variants(bake_variants)
      }
    ),
    list(
      title = "The dates layout",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(arg = "layout", stages = "date"),
      new = paste(
        "`layout = \"dates\"` draws a table of lanes by stages, one stage a day, from the stages' `date`.",
        "(Experimental.)"
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status")),
          showcase_pick(bake_stages, c("id", "label", "date")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale",
          layout = "dates"
        )
      }
    ),
    list(
      title = "Hidden and disabled cards",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(cards = c("hidden", "disabled", "reason")),
      new = paste(
        "A card with `hidden = TRUE` is left out of the picture. A card with `disabled = TRUE` is dimmed and cannot be",
        "chosen; its `reason` shows on the card."
      ),
      build = function() {
        stage_map(
          showcase_pick(bake_cards, c("id", "label", "stage", "lane", "status", "hidden", "disabled", "reason")),
          showcase_pick(bake_stages, c("id", "label")),
          showcase_pick(bake_lanes, c("id", "label")),
          statuses = bake_statuses,
          title = "A bake sale"
        ) |>
          add_links(showcase_pick(bake_links, c("from", "to", "kind")), kinds = bake_kinds)
      }
    ),
    list(
      title = "Options and whole-number ids",
      # The inputs this step adds, by table (or `arg` for an argument of stage_map()).
      uses = list(
        arg = c("statuses", "legend", "panels", "motion", "cell_columns", "bundle_links", "dismiss", "player")
      ),
      new = paste(
        "Ids can be whole numbers. `cell_columns = 2` puts up to two cards side by side in a cell, and",
        "`bundle_links = TRUE` draws the links of one card as one trunk. `legend`, `panels` and `motion` can be",
        "turned off, `player = TRUE` shows the player without steps, `dismiss = \"any\"` lets a click outside the map",
        "let go of a pick, and `statuses` can be a named vector of words."
      ),
      build = function() {
        stage_map(
          crowd_cards,
          crowd_stages,
          crowd_lanes,
          title = "Many cards in a cell",
          statuses = c(done = "Finished"),
          legend = FALSE,
          panels = FALSE,
          motion = FALSE,
          cell_columns = 2,
          bundle_links = TRUE,
          dismiss = "any",
          player = TRUE
        ) |>
          add_links(crowd_links)
      }
    )
  )
}

# The R code of a map as the app shows it: what stage_map_code() writes, with the map kept in `map`, so that the
# line stage_map_studio(map) after it runs.
showcase_code <- function(map) {
  checkmate::assert_class(map, "stagemap_widget")
  code <- unclass(stage_map_code(map))
  at <- grep("^stage_map\\(", code)
  code[[at[[1L]]]] <- sub("^stage_map\\(", "map <- stage_map(", code[[at[[1L]]]])
  code
}

# --- The large map: releasing version 2 of a small scheduling app -------------------------------------------------

large_stages <- showcase_table(
  "
id|label|kicker|text|date
disc|Discover|Month 1|Listen to customers and look at what they use.|2026-03-02
def|Define|Month 1|Agree the goals, the scope and the risks.|2026-03-09
des|Design|Month 2|Screens, interfaces and the data model.|2026-03-16
bld|Build|Months 2 to 4|The features are written and tested as they go.|2026-03-23
ver|Verify|Month 4|Testing, security and the pilot users.|2026-03-30
stg|Stage|Month 5|A full rehearsal, and the go / no-go meeting.|2026-04-06
lch|Launch|Month 5|The release goes out in stages.|2026-04-13
lrn|Learn|Month 6|What the release did, and what comes next.|2026-04-20
"
)
large_lanes <- showcase_table(
  "
id|label|text
prod|Product|What to build, and for whom.
dsn|Design|How it looks and reads.
eng|Engineering|The code.
qa|Quality|Tests and checks.
ops|Operations|Servers, people and rollout.
"
)
large_cards <- showcase_table(
  "
id|label|stage|lane|status|text|milestone|zone|variants
interviews|Customer interviews|disc|prod|done|Twelve calls with people who use it every day.||
survey|Usage survey|disc|prod|done|||
bench|Market scan|disc|prod|done|||
research|Usability study|disc|dsn|done|||
debt|Tech debt review|disc|eng|done|||
audit|Support ticket review|disc|ops|done|||
goals|Goals and measures|def|prod|done|What *success* looks like, in numbers.|TRUE|
scope|Scope for 2.0|def|prod|done|||
reqs|Requirements|def|prod|done|||
flows|User flows|def|dsn|done|||
arch|Architecture options|def|eng|done|||
risks|Risk list|def|ops|done|Each risk has an owner and a plan.||
budget|Budget|def|ops|done|||
wire|Wireframes|des|dsn|done|||
visual|Visual design|des|dsn|done|||
tokens|Design tokens|des|dsn|done|||
api|Interface design|des|eng|done|||
data|Data model|des|eng|done|||
testplan|Test plan|des|qa|done|||
privacy|Privacy review|des|ops|done|No personal data leaves the app without a reason.||
cps|Capacity plan|des|ops|done|||
shell|App shell|bld|eng|done|||
cal|Calendar view|bld|eng|running|||
invite|Invitations|bld|eng|blocked|Waits for the privacy review.||
remind|Reminders|bld|eng|waiting|||
sync|Sync service|bld|eng|running||||full
comps|Component library|bld|dsn|done|||
copy|Interface text|bld|dsn|running|||
autotest|Automated tests|bld|qa|running|||
pipeline|Build pipeline|bld|ops|done|||
unit|Unit tests pass|ver|qa|running|||
integ|Integration tests|ver|qa|waiting|||
access|Accessibility check|ver|qa|waiting|||checks|
perf|Performance test|ver|qa|failed|Too slow with 5,000 events.||checks|full
bash|Bug bash|ver|qa|waiting|||checks|
sec|Security review|ver|ops|waiting|||
fixes|Fix list|ver|eng|waiting|||
uat|Pilot users' feedback|ver|prod|waiting|||
staging|Staging environment|stg|ops|waiting|||
migrate|Data migration rehearsal|stg|eng|waiting|||
rollback|Rollback plan|stg|ops|waiting|||
docs|Help pages|stg|prod|waiting|||signoff|
train|Support training|stg|ops|waiting||||full
notes|Release notes|stg|prod|waiting|||signoff|
gonogo|Go / no-go meeting|stg|prod|waiting|Everyone with a veto is in the room.|TRUE|signoff|
flag|Feature flags on|lch|eng|waiting|||
deploy|Deploy|lch|ops|waiting|||
rollout|Staged rollout|lch|ops|waiting|||
mon|Monitoring watch|lch|ops|waiting|||
hotfix|Hotfix window|lch|eng|skipped|Only used if monitoring finds a fault.||
announce|Announcement|lch|prod|waiting|||
launch|Launch day|lch|prod|waiting||TRUE|
metrics|Measure adoption|lrn|prod|waiting|||
feedback|Collect feedback|lrn|prod|waiting|||
retro|Retrospective|lrn|prod|waiting|||
backlog|Next backlog|lrn|prod|waiting|||
survey2|Follow-up survey|lrn|dsn|waiting||||full
fixes2|Performance follow-ups|lrn|eng|waiting||||full
incidents|Incident review|lrn|ops|waiting|||
costs|Cost review|lrn|ops|waiting||||full
"
)
# Whoever owns a lane owns its cards.
large_cards$sub <- unname(c(prod = "Ana", dsn = "Cho", eng = "Dev", qa = "Eli", ops = "Ben")[large_cards$lane])
large_links <- showcase_table(
  "
from|to|kind|label|step
interviews|goals|hand||
survey|goals|hand||
bench|scope|hand||
research|flows|hand||
debt|arch|hand||
audit|risks|hand||
goals|scope|||
scope|reqs|||
risks|reqs|check||
budget|scope|tie||
risks|budget|info||
reqs|flows|||
reqs|wire|||
flows|wire|||
arch|api|||
arch|data|||
reqs|testplan|||
risks|privacy|check||
budget|cps|info||
wire|visual|||
visual|tokens|||
api|data|tie||
tokens|comps|||
visual|comps|||
wire|copy|info||
api|shell|||
data|sync|||
cps|pipeline|info||
privacy|invite|block|Waits for review|
testplan|autotest|||
shell|cal|||
shell|invite|||
comps|cal|||
sync|cal|||
cal|remind|||
invite|remind|||
copy|remind|info||
pipeline|autotest|||
autotest|unit|||
pipeline|unit|||
cal|integ|||
invite|integ|||
remind|integ|||
sync|perf|||
comps|access|||
copy|access|info||
unit|integ|||
integ|bash|||
integ|sec|check||
invite|sec|check||
access|fixes|check||
perf|fixes|||
sec|fixes|||
bash|fixes|||
fixes|uat|||fixed
integ|staging|||
staging|migrate|||
migrate|rollback|check||
uat|docs|info||
docs|train|||
docs|notes|||
uat|gonogo|check|Sign-off|
sec|gonogo|check||
perf|gonogo|||
rollback|gonogo|||
train|gonogo|||
gonogo|flag|||
gonogo|deploy|||
flag|deploy|tie||
deploy|rollout|||
rollout|mon|||launched
mon|hotfix|check||
rollout|launch|||
notes|announce|||
announce|launch|||
launch|metrics|||
launch|feedback|||
mon|incidents|||
feedback|survey2|||
metrics|retro|||
feedback|retro|||
incidents|retro|||
retro|backlog|||
metrics|costs|||
hotfix|fixes2|||
fixes2|backlog|||
survey2|backlog|||
costs|backlog|||
"
)
# A link to or from a card that is only in the full release is only in the full release.
large_only_full <- large_cards$id[!is.na(large_cards$variants)]
large_links$variants <- ifelse(large_links$from %in% large_only_full | large_links$to %in% large_only_full, "full", NA)
large_kinds <- showcase_table(
  "
id|label|line|end|tone|quiet
hand|Hands over|solid|arrow||
check|Needs a check|dashed|ring|warn|
info|Informs|dotted|arrow|muted|TRUE
block|Waits for|dashdot|ring|bad|
tie|Belongs together|solid|none|teal|
"
)
large_statuses <- showcase_table(
  "
id|label|tone|icon
blocked|Blocked|bad|lock
"
)
large_zones <- showcase_table(
  "
id|label|text|note|tone
checks|Can stop the release|A failure here holds the release back.|The three checks are re-run after every fix.|violet
signoff|Needs sign-off|Help pages, release notes and the meeting.|A card here is done when its people say yes.|orange
"
)
large_steps <- showcase_table(
  "
id|label|kicker|text|stage
built|The build wraps up|Month 4|Every feature is in, and the privacy review has let invitations through.|bld
verified|Verification|Month 4|Most tests pass; the performance test does not.|ver
fixed|The fixes go back to build|Month 4|The fix list is worked through, and the tests run again.|ver
rehearsed|Staging|Month 5|The rehearsal passes and the meeting says go.|stg
launched|Launch|Month 5|The release goes out in stages; the hotfix window is not needed.|lch
learned|Learning|Month 6|The first numbers and the first feedback come in.|lrn
"
)
large_changes <- showcase_table(
  "
step|card|status|stage|hidden
built|cal|done||
built|invite|done||
built|remind|done||
built|sync|done||
built|copy|done||
built|autotest|done||
verified|unit|done||
verified|integ|running||
verified|access|running||
verified|sec|running||
fixed|perf|done||
fixed|fixes|running|bld|
fixed|integ|done||
fixed|access|done||
fixed|sec|done||
fixed|bash|done||
rehearsed|fixes|done|ver|
rehearsed|uat|done||
rehearsed|staging|done||
rehearsed|migrate|done||
rehearsed|rollback|done||
rehearsed|gonogo|done||
launched|flag|done||
launched|deploy|done||
launched|rollout|done||
launched|announce|done||
launched|launch|done||
launched|hotfix|||TRUE
learned|metrics|running||
learned|feedback|running||
learned|retro|running||
"
)
large_variants <- data.frame(id = c("full", "lite"), label = c("Full release", "Lite release"))

# The large map, in the grid layout unless `layout` says another: 60 cards, 8 stages, 5 lanes, every kind of link, two
# zones, six steps and two variants. `cell_columns` and `bundle_links` are those of stage_map().
showcase_large_map <- function(layout = "grid", cell_columns = 1, bundle_links = FALSE) {
  checkmate::assert_choice(layout, c("grid", "levels", "dates"))
  checkmate::assert_flag(bundle_links)
  args <- list(
    large_cards,
    large_stages,
    large_lanes,
    title = "Releasing version 2 of a scheduling app",
    statuses = large_statuses,
    layout = layout,
    cell_columns = cell_columns,
    bundle_links = bundle_links
  )
  if (identical(layout, "levels")) {
    args$target <- "launch"
    args$variant <- "full"
  }
  do.call(stage_map, args) |>
    add_links(large_links, kinds = large_kinds) |>
    add_zones(large_zones) |>
    add_steps(large_steps, changes = large_changes, intro = "From the end of the build to the first numbers") |>
    add_variants(large_variants)
}

# The pair of stages the large map's "no link" check starts on: every card of the first has a direct link to a card
# of the second, so sm_missing() answers none.
large_check <- c(stage = "disc", linked_to = "def")

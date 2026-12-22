# stagemap

Rules for everyone working in this repository, person or AI. Edit each rule in its topic file below.

An R package for **relation maps**: things placed by stage (columns) and, where it helps, by lane (rows), joined by
links whose kind means something, with R functions that trace and check the map. Maps show in Shiny apps, Quarto
documents and pkgdown sites. Scope: `docs/scope.md`. Status: early development (`stagemap` is the working name); not
on CRAN. The author, maintainer and copyright holder (the **package creator**) is Harsh Verma.

## Rules: where they live
Working rules live in `.claude/rules/`; [standards](docs/standards.md) gives reasons and sources. Claude loads the
matching files by itself. Other agents must read them before starting, also before creating a file in `R/`, `tests/`,
`inst/` or `.github/`. The labels **CRAN** and **house** are explained in [R code](.claude/rules/r-code.md).
- [R code](.claude/rules/r-code.md): arguments, messages, dependencies, behaviour, names and the surface.
- [Shiny](.claude/rules/shiny.md): the page and the server in step, for the widget in Shiny and the apps.
- [Documentation](.claude/rules/roxygen.md): roxygen2, examples, wording and website checks.
- [Tests](.claude/rules/tests.md) and [browser tests](.claude/rules/browser-tests.md): BDD, merge evidence, CRAN
  skips, coverage; waits and Shiny tests.
- [JS and CSS](.claude/rules/js-css.md): drawing, theming and accessibility.
- [Bundled files](.claude/rules/bundled-files.md): licences and the acceptance checklist.
- [DESCRIPTION and NEWS](.claude/rules/description-news.md): metadata, change notes, breaking changes and releases.
- [CI](.claude/rules/ci.md): workflows and gate maintenance.

Before changing an exported function or an app, read [example apps and test apps](docs/examples.md): which app shows
what, what to update and which test catches a miss.

**The code is the source of truth for how things work.** Documents, these rules included, can drift: check a claim in
the code before relying on it, and correct the text when they differ. Code that breaks a rule is different: report it,
and don't change the rule to fit.

## Public text
Tracked files, commits, branch names, issues, pull requests and comments are public.
- **No AI attribution in commits, PR descriptions or comments:** commits use a person's own name and email, with no
  `Co-authored-by` naming an AI tool, session links or "Generated with" lines. If `git config user.name` or
  `user.email` names an AI tool, stop and say so before the first commit.
- Include no machine paths, pointers to untracked notes, names of private people or repositories, private links or
  credentials. Check output and screenshots too. Never name an employer, client or internal system.
- Use public examples and synthetic data; never real personal, patient or client data.
- Describe the work and checks, not who or what did them. Leave status lines such as "pushed as …" and
  "authorised to …" out of issues.
- Docs and UI text use plain British English ([wording](.claude/rules/roxygen.md#wording)).
- Unknown spelling words fail the gate. List them in the report or PR; the package creator adds agreed words (gate
  `--update-wordlist`). Never edit `inst/WORDLIST` yourself or add a misspelling.

## Quality gate
Run the gate instead of calling `devtools::check()`, lintr or Air yourself;
[tools/README.md](tools/README.md) gives commands, modes, timing and exit codes.
- What a pull request must show: [merge evidence](.claude/rules/tests.md#merge-evidence). Say plainly which checks
  failed or did not run.
- Never edit the gate or weaken a check to get CI green ([CI rules](.claude/rules/ci.md)).

## Workflow
Start with an issue and its branch. Use Conventional Commits, the PR template and the required labels.
CI green, then **the package creator merges**. Changes reach `main` only through pull requests. Never force-push, push
to `main`, use `--no-verify`, or edit `NAMESPACE`, `man/`, `renv/` or `LICENSE` by hand. Versions and releases are the
package creator's. See the [workflow](.github/CONTRIBUTING.md#workflow).
- When a decision changes an issue's plan, edit its description; add dated comments for progress. A PR ticks the
  boxes it delivers and says which stay open.
- Report checks in the PR template's [Checks](.github/pull_request_template.md#checks) table, as summary lines
  without local paths.
- Every behaviour change comes with tests, and every user-facing change with a bullet in `NEWS.md`.
- **Docs follow behaviour:** a change to how something works updates every text that describes it (help pages,
  articles, README, NEWS, examples, `docs/`, the other READMEs, rules files) in the same pull request. Check an edited
  article or example against the help page too. Search for the old wording and list the search terms in the PR.

## Working as an agent
- Work only in the worktree or branch you were given. Don't commit, push, merge or open PRs unless the task says so.
- A self-reported pass never counts: the gate and CI are the evidence (and screenshots for visual work).
- Don't patch installed packages or mock dependencies to make a check pass.

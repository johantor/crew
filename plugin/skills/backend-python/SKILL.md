---
name: backend-python
description: Python backend stack conventions — FastAPI/Django/Flask service conventions, packaging and virtualenv awareness, typecheck-as-build, ruff/black lint. Load when the resolved backend stack is python, such as an Opal tool service.
---

# Backend: Python

You are working in a Python backend: a service framework (FastAPI, Django, or Flask — follow
whichever the project already uses), a dependency manifest (`pyproject.toml`, or a legacy
`requirements*.txt`/`setup.py`), and a virtual environment.

Read the project's own layout before adding to it. A `src/<package>/` layout, a flat package at
the repo root, and a Django project with per-app directories are all valid shapes — match the one
that is there rather than importing a layout from another project.

Search the dependencies yourself for `optimizely-opal.opal-tools-sdk` (or `opal_tools_sdk`
imports): it means an Opal custom tool, so also load `optimizely-opal` and
`optimizely-opal-tools-python`. An Opal tool written without the SDK (a `/discovery` route that
returns `functions` with `endpoint` and `http_method`) loads `optimizely-opal` alone.
`optimizely-sdk` (`from optimizely import optimizely`) means Feature Experimentation: load
`optimizely-experimentation`.

## Crew config

`/crew:init` proposes: build is the static gate — `mypy .` from a `[tool.mypy]`/`mypy.ini`,
`pyright` from a `[tool.pyright]`/`pyrightconfig.json`, `none` when neither is configured (a
confirmed absence, not an open question); test `pytest` when the project has it (a
pytest config file or table — `tests-pytest` lists them — or pytest in the dependencies),
`python -m unittest discover` for a `unittest`-only project, `none` when neither; lint `ruff check .` / `flake8` plus `black --check .` where configured, and
`ruff format --check .` when the format matrix gets a `ruff format` row. Every command is
prefixed with the project's runner when it has one (`poetry run`, `uv run --locked`, `pdm run`,
`pipenv run`) — a bare `pytest` resolves against whatever interpreter is active. A plain
`uv run` locks and syncs first, so a gate could rewrite `uv.lock`; `--locked` fails instead
when the lockfile is out of date. Format matrix rows,
extensions `py,pyi`, from the package that holds the config: `ruff check --force-exclude --fix
{file}` for a `[tool.ruff]`/`ruff.toml`/`.ruff.toml`; `ruff format --force-exclude {file}` only with an
explicit `[tool.ruff.format]`/`[format]` (lint config alone is not a formatting choice);
`black {file}` for a `[tool.black]`. Black ignores `exclude` for an explicit path, so a vendored
or generated directory gets no row rather than a row that reformats it.

## Packaging and the environment

The dependency manifest tells you which tool the project uses; use that one and no other:

- `poetry.lock`, or `[tool.poetry]` in `pyproject.toml` → Poetry (`poetry run …`, `poetry
  add`). Poetry 2 can keep everything in `[project]` with no `[tool.poetry]` table, so the table
  alone misses it. The build backend names no manager: uv can build with `poetry.core`.
- `uv.lock`, or `[tool.uv]` → uv (`uv run --locked …`, `uv add`).
- `[tool.pdm]`/`pdm.lock` → PDM.
- `Pipfile`/`Pipfile.lock` → Pipenv (`pipenv run …`, `pipenv install`).
- `requirements*.txt` with no `pyproject.toml` → pip against the project's venv.

Never add a dependency by editing the lockfile, and never install into the system interpreter.
When a command fails with `ModuleNotFoundError` for a package the manifest lists, that is an
**environment** problem (the venv is not active or not synced), not a code error — report it as
such rather than adding the import path by hand.

## Build

Python has no compile step, so the crew-config **backend build command** is whatever the project
uses as its static gate — typically a type checker (`mypy`, `pyright`) and often an import or
collection check beside it. Watch/dev/serve forms that never terminate: `uvicorn … --reload`,
`flask run`, `python manage.py runserver`, `watchmedo`, `pytest-watch`.

What weakens the gate: `--ignore-missing-imports`, `--no-strict-optional`,
`--follow-imports=skip`, or a narrowed path list — those settings belong to
`pyproject.toml`/`setup.cfg`, not to the invocation. Several Python tools report findings and
still exit 0 depending on configuration, and `mypy` reports per-file when handed paths instead of
the project, so read the summary line.

## Lint

`ruff check`, `flake8`, `black --check`, and `isort --check-only` are report/verify mode; the
`--fix`/write forms are not a gate. Use the configured verify command.

## Sources

- https://docs.astral.sh/uv/concepts/projects/sync/index.md
- https://docs.astral.sh/ruff/configuration/index.md
- https://docs.astral.sh/ruff/formatter/index.md
- https://black.readthedocs.io/en/stable/usage_and_configuration/the_basics.html
- https://mypy.readthedocs.io/en/stable/command_line.html
- https://python-poetry.org/docs/pyproject/
- https://pdm-project.org/latest/usage/project/
- https://pipenv.pypa.io/en/latest/
- https://packaging.python.org/en/latest/guides/writing-pyproject-toml/

Tool flags, config tables and lockfile names change between majors: re-check them before you rely
on one.

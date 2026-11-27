# Contributing

1. Fork the repo and create a branch: `git checkout -b feat/my-change`
2. Keep changes focused; update docs and `CHANGELOG.md` when behaviour changes.
3. Run the checks locally before opening a PR:
   ```bash
   shellcheck scripts/*.sh
   yamllint .
   promtool check rules config/prometheus/alert.rules.yml
   ```
4. Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`).
5. Never commit secrets (webhooks, keys, tokens). Use `.env.example` for placeholders.

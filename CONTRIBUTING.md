# Contributing

Thanks for helping make this guide clearer and safer. The best contributions come from people who followed a chapter and hit a snag. That snag is evidence, and evidence is what changes the text.

## Before you start

- For a typo, a broken link, or a moved dashboard label, open a pull request directly.
- For a chapter change, a new step, or a changed command, open an issue first. Say which chapter, what you did, what you expected, and what happened. Link the official documentation behind your proposed change.
- For a security problem in the guide, the examples, or the checker, follow [SECURITY.md](SECURITY.md). Do not post exploit detail or a real secret in a public issue.

## Rules that keep readers safe

1. **Order is safety.** For a private tool, Cloudflare Access is created before the hostname is published. Never propose a change that opens a public door before the private path is proven.
2. **Placeholders only.** Use `example.com`, `app.example.com`, `youruser`, and `my-server`. Never commit a real token, private key, password, address, hostname, or account detail, in a file or in commit history.
3. **Check it against the official source.** Commands, prices, free plan limits, and dashboard labels come from current official Tailscale, Cloudflare, Ubuntu, or Docker documentation. Date every price and limit you touch. A fact you only found in secondary reporting is labelled as reported, never stated as proven.
4. **Plain language.** Short sentences. Everyday words. Jargon explained in one line the first time it appears. One action per numbered step. Warnings before the risky step, not after it. Every step carries its reason.
5. **Keep the chapter shape.** Picture, plain idea, why, do it, check it worked, if it fails, undo it. A change that breaks the shape needs a strong reason in the issue.
6. **The checker stays read-only.** It reports and never changes anything, never asks for sudo, and never prints secrets. A checker change needs a test that proves the new behaviour and a test that would catch the old bug.
7. **Examples stay generic.** Any country, currency, provider, team size, and app should work. No reference to any other project.

## Running the tests

```bash
bash tests/test-check-server.sh
shellcheck scripts/check-server.sh tests/test-check-server.sh
```

Both must pass before you push. The test suite is plain bash with stub tools and fixture configs, so it runs on any machine with bash and needs no server, no account, and no network.

## Commits and pull requests

- Work on a feature branch, never directly on `main`.
- Make small, atomic commits, one logical change each, in Conventional Commits form, such as `docs: fix tunnel token rotation steps` or `fix: report dead cloudflared service as FAIL`.
- Open a pull request against `main` with a short summary of what changed and why, plus `Closes #12` when it closes an issue.
- Update the README, the chapter table, and the changelog in the same pull request when your change affects them.
- Fill in the pull request template honestly, including what you did not test. Built is not proven, and saying so is a strength here.

## What gets merged

A change merges when it is accurate against a dated official source, safe in its order of steps, plain in its language, free of real secrets, and covered by tests where code changed. If a fact cannot be verified, the honest options are to label it as reported with its date, or to leave it out. Guessing is the one option that never merges.

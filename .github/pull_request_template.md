## What changed

<!-- One or two plain sentences. Name the chapter, example, or script. -->

## Why

<!-- The reader problem this fixes, and the evidence: an issue, a snag
     report, or a dated official source. Link the official page for any
     command, price, limit, or dashboard label you touched. -->

Closes #

## Safety check

- [ ] Step order stays safe: private paths are proven before public doors close, and Access is created before a private hostname is published.
- [ ] Placeholders only. No real token, key, password, address, hostname, or account detail in files or commits.
- [ ] The checker stays read-only, asks for no sudo, and prints no secrets. Any checker change has a test.
- [ ] Examples keep the safe shape: loopback binds, non-root containers, one-way Tailscale policy, catch-all 404 last.

## Writing check

- [ ] Short sentences, everyday words, jargon explained in one line, one action per step, warnings before risky steps.
- [ ] Every price, limit, and dashboard label carries a checked date or a link to the official page.
- [ ] A fact from secondary reporting is labelled as reported, never stated as proven.

## Tests

<!-- Paste the real output. Built is not proven, so say what you ran
     and what you did not run. -->

```bash
bash tests/test-check-server.sh
shellcheck scripts/check-server.sh scripts/fresh-server-test.sh tests/test-check-server.sh
```

- [ ] Checker tests pass.
- [ ] Shellcheck passes.
- [ ] README, chapter table, and changelog updated in this pull request where the change affects them.

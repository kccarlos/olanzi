# Security Policy

## Reporting a vulnerability

Please report security problems privately through
[GitHub Security Advisories](https://github.com/kccarlos/olanzi/security/advisories/new),
not as a public issue. Include the Olanzi Open version and steps to reproduce.
You will get a reply within a week.

## Supported versions

Only the latest release receives fixes. Update with **Update Now** in the menu bar panel or
`brew upgrade --cask olanzi-open`.

## Scope

Olanzi Open runs locally, talks to the Vibe Key over USB HID, and posts keyboard events with
the Input Monitoring and Accessibility permissions you grant. Its only network request is the
optional daily update check to `api.github.com`.

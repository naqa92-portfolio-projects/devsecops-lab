# Handling a CVE

The image starts from `python:3.15-slim`, a Debian base. Grype finds more than a hundred matches in it, most of them without a published fix. Treating them all the same way would make the check unusable.

## The rule

| Case | What CI does |
|---|---|
| High or critical CVE **with** a fix | it fails: updating is enough |
| CVE without a fix, or less severe | it reports it in the Security tab and the job summary |
| CVE that does not affect the image | it dismisses it, if a VEX statement justifies it |

The Dockerfile applies Debian updates on every build, which settles most cases of the first row.

## Dismissing a CVE

An ignore rule in the scanner's configuration says *what* to ignore, never *why*. [OpenVEX](https://openvex.dev) is a standard format that carries both. `security/vex.openvex.json` holds one statement:

| Field | Value |
|---|---|
| CVE | `CVE-2011-3374`, in `apt` |
| Product | the `notes` image, packages `apt` and `libapt-pkg7.0` |
| Status | `not_affected` |
| Justification | `vulnerable_code_not_present`: the flaw is in `apt-key`, which apt 3 no longer ships |

The claim can be checked: the image contains no `apt-key` file. The statement goes through a pull request like code, with an author, a date and a reviewer.

```bash
devbox run -- task demo:vex
```

Grype then shows the CVE as `suppressed by VEX`. It stays visible in the job summary, but no longer reaches the Security tab.

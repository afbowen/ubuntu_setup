# Repository instructions

Before starting work, retrieve and read the pinned
[Engineering Standards](https://github.com/afbowen/eng-standards/blob/de3c731838d6cc3e82a652cc644ce46419c6dba8/STANDARDS.md).
A local `eng-standards` checkout with that Git revision also suffices. If access
fails, report the failure and pause affected work.

- [README](README.md) specifies the Ubuntu setup and verification commands.
- Use an isolated checkout for development if the working repository supplies
  the machine's active shell files.
- Default verification uses temporary homes and command fakes. The maintainer
  authorizes real package installation, system configuration, service activation,
  and hardware or remote operations on named targets separately.
- Use the pinned standards' pull-request workflow and attach verification evidence.
  Keep account identities, site/device addresses, credentials, and editor history
  outside the shared repository.

# setup-prism

Install the [Prism](https://github.com/sdiehl/prism) compiler in GitHub Actions.

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: sdiehl/setup-prism@v1
  - run: prism build
```

Pin a version:

```yaml
- uses: sdiehl/setup-prism@v1
  with:
    version: 0.33.0
```

## Inputs

| Name      | Default               | Description                                        |
| --------- | --------------------- | -------------------------------------------------- |
| `version` | `latest`              | Release to install.                                |
| `llvm`    | `true`                | Install the LLVM 22 clang that native builds need. |
| `token`   | `${{ github.token }}` | Token for the release lookup.                      |

## Outputs

| Name      | Description                 |
| --------- | --------------------------- |
| `version` | Installed Prism version.    |
| `path`    | Path of the `prism` binary. |

## Runners

`macos-latest`, `ubuntu-latest`, `ubuntu-24.04-arm`.

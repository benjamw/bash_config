# bash_config

Bash configuration files. The real config lives here; the home directory holds one-line stubs that source these files.

## Setup

Create these two stubs in `~`:

**`~/.bashrc`**
```bash
[ -f ~/bash_config/.bashrc ] && . ~/bash_config/.bashrc
```

**`~/.bash_profile`**
```bash
[ -f ~/bash_config/.bash_profile ] && . ~/bash_config/.bash_profile
```

## Environment variables

Secret/machine-specific env vars go in `~/bash_config/.env_vars` (gitignored). Copy `.env_vars.example` to get started:

```bash
cp ~/bash_config/.env_vars.example ~/bash_config/.env_vars
```

# What this project for?

If you want to use self-hosted GitHub Runners. Currently works only on **MacOS with ARM processor**.



# Idea

You have a free time and you want to code a little you own project. So you only need:
1. start Docker or [OrbStack](https://orbstack.dev/);
2. run single `github-runner-ubuntu` container;
3. the runner polls GitHub for new jobs and executes your [workflow](https://docs.github.com/en/actions/learn-github-actions/understanding-github-actions#workflows);
4. stop the container when you finish (via `CTRL+C` in terminal).



# Setup

1. Generate your personal [access token](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens).
2. Set `GITHUB_TOKEN` environment variable with your access token value.
3. Set correct `ORGANIZATION` and `REPO` values in `env` file.
4. Build runner image (based on `ubuntu:24.04`). Use the build script from the repository root — it first checks that the intermediate certificate is in place (`runner/intermediate.der`; it is imported into the JDK trust store and, being `*.der`, is not committed to the repository) and then runs `docker build`:
```
./build.sh
```
or on Windows: `build.bat`. Extra arguments are passed through to `docker build`, e.g. `./build.sh --build-arg RUNNER_VERSION=2.339.0` to pin a specific `actions/runner` release (by default the latest one is downloaded). Manual build works too:
```
cd runner
docker build -t github-runner-ubuntu .
```
5. Run self-hosted GitHub runner (the container registers the runner and polls GitHub for jobs):
```
docker run --rm -e GITHUB_TOKEN=$GITHUB_TOKEN --env-file env github-runner-ubuntu:latest
```
If your workflow needs Docker inside the runner (for example `docker build`), mount the Docker socket:
```
docker run --rm -e GITHUB_TOKEN=$GITHUB_TOKEN --env-file env -v /var/run/docker.sock:/var/run/docker.sock --group-add $(stat -c '%g' /var/run/docker.sock) github-runner-ubuntu:latest
```

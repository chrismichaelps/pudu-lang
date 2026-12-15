---
type: module
path: "@root/deploy/playground-runner.Dockerfile"
fidelity: Active
domain: "[[website App Playground]]"
subsystem: "[[website App Playground]]"
tags: [module, deploy, container, playground]
aliases: [Playground Runner Image]
---

# Playground Runner Image

## Purpose and interface

Container image for the website playground's runner service. The image is a single stage on
`alpine:3.20` and carries three executables: the `playground-runner` service, the
`pudu` compiler it invokes for each program, and a sandbox script. The compiler's standard library
is copied beside it. The runner listens on port 8090 and runs as an unprivileged user with
UID 10001. It exposes a health endpoint that a container health check polls.

The build order is stated in the header: the musl runtime is built first, then the runner
executable is built against it, then the image.

Every setting the runner reads is listed in one `ENV` block so the image documents itself.
The shared secret, `PUDU_PLAYGROUND_TOKEN`, is deliberately absent and must be supplied when the
container starts.

## Grill Log

- **Q:** Why is the secret not set in the image? **A:** The runner refuses to listen beyond the
  loopback address without the token, and a token baked into an image would be readable by anyone
  holding that image.
- **Q:** Why does the sandbox fail closed? **A:** Where the host forbids user namespaces, the
  runner answers that it cannot isolate programs; it never runs them unisolated.
- **Q:** Why is the compiler copied from the same runtime as the runner? **A:** A program in the
  playground is compiled by the same release it was written for.

## Referenced by

[[website App Playground]]

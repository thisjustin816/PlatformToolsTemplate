# Releases

CI sets every version. When a change is merged to `main` and passes the tests, the release job in
[ci.yml](../.github/workflows/ci.yml) picks the next version, builds the modules with it, tags the
commit and publishes a GitHub release with the built modules attached.

- The major and minor version come from `ReleaseLine` in [template.psd1](../template.psd1). Change it in
  the pull request that needs it: raise the minor version for new commands or parameters, and the major
  version for a change that breaks existing configuration or callers.
- The patch number is the one after the latest tag of that line. Running the job again for a released
  commit changes nothing.
- `ModuleVersion` in the source manifests is a placeholder. Never edit it or create a version tag by hand.

`./tools/Get-ReleaseVersion.ps1` shows the version the current commit would get.

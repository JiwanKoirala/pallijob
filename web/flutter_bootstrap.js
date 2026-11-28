{{flutter_js}}
{{flutter_build_config}}

// The Hosting build adds a release version to the bootstrap URL.
const version = new URL(document.currentScript.src).search;
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) {
    build.mainJsPath += version;
  }
}

// Let Flutter update existing workers to the generated self-retiring worker.
_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
});

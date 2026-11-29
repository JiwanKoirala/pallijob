{{flutter_js}}
{{flutter_build_config}}

// The Hosting build adds a release version to the bootstrap URL.
const version = new URL(document.currentScript.src).search;
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) {
    build.mainJsPath += version;
  }
}

const splash = document.getElementById('pallijob-splash');
const hideSplash = () => splash?.classList.add('is-hidden');
window.addEventListener('flutter-first-frame', hideSplash, { once: true });

// Let Flutter update existing workers to the generated self-retiring worker.
_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
  onEntrypointLoaded: async (engineInitializer) => {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    window.setTimeout(hideSplash, 7000);
  },
});

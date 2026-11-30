{{flutter_js}}
{{flutter_build_config}}

// The Hosting build adds a release version to the bootstrap URL.
const bundlePath = '__PALLIJOB_BUNDLE__';
const version = new URL(document.currentScript.src).search;
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) {
    build.mainJsPath = bundlePath.startsWith('bundles/')
      ? bundlePath + build.mainJsPath
      : build.mainJsPath + version;
  }
}

const enginePath = '__PALLIJOB_CANVASKIT__';
const config = enginePath.startsWith('canvaskit/')
  ? { canvasKitBaseUrl: new URL(enginePath, document.baseURI).href }
  : {};
const startup = window.pallijobStartup;
startup?.('bootstrap');
window.addEventListener('flutter-first-frame', () => startup?.('first-frame'), { once: true });
const failed = () => startup?.('failed');

// Let Flutter update existing workers to the generated self-retiring worker.
_flutter.loader.load({
  config,
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}},
  },
  onEntrypointLoaded: async (engineInitializer) => {
    try {
      startup?.('entrypoint-ready');
      const appRunner = await engineInitializer.initializeEngine(config);
      startup?.('engine-ready');
      await appRunner.runApp();
    } catch {
      failed();
    }
  },
}).catch(failed);

(function () {
  var hint = document.getElementById("apk-hint");
  var radios = document.querySelectorAll('input[name="apk"]');
  var buttons = document.querySelectorAll("a.js-apk");
  if (!radios.length || !buttons.length) return;

  var release = null;
  var fallbackTag = "v2.8.2";

  function githubAsset(tag, suffix) {
    var version = tag.charAt(0) === "v" ? tag.slice(1) : tag;
    return {
      url: "https://github.com/obsexion/FitnessPlan/releases/download/" + tag + "/FitnessPlan-" + version + "-" + suffix,
      source: "GitHub",
      name: "FitnessPlan-" + version + "-" + suffix
    };
  }

  function assetFor(suffix) {
    var assets = (release && release.assets) || [];
    for (var i = 0; i < assets.length; i++) {
      var asset = assets[i];
      if (!asset.name || !asset.browser_download_url) continue;
      if (asset.name.slice(-suffix.length) !== suffix) continue;
      return { url: asset.browser_download_url, source: "Gitee", name: asset.name };
    }
    if (release) return githubAsset(release.tag_name || fallbackTag, suffix);
    if (suffix === "android-arm64-v8a.apk") {
      return {
        url: "https://gitee.com/obsexionx/FitnessPlan/releases/download/" + fallbackTag + "/FitnessPlan-2.8.2-" + suffix,
        source: "Gitee",
        name: "FitnessPlan-2.8.2-" + suffix
      };
    }
    return githubAsset(fallbackTag, suffix);
  }

  function sync() {
    var selected = document.querySelector('input[name="apk"]:checked') || radios[0];
    var asset = assetFor(selected.value);
    buttons.forEach(function (button) {
      button.href = asset.url;
    });
    if (hint) {
      hint.textContent = asset.source === "Gitee"
        ? "从 Gitee 下载 " + asset.name
        : "Gitee 上没有这个安装包，从 GitHub 下载 " + asset.name;
    }
  }

  radios.forEach(function (radio) {
    radio.addEventListener("change", sync);
  });

  fetch("https://gitee.com/api/v5/repos/obsexionx/FitnessPlan/releases/latest")
    .then(function (response) { return response.ok ? response.json() : null; })
    .then(function (data) {
      if (data && data.tag_name && data.assets) release = data;
      sync();
    })
    .catch(function () { sync(); });

  sync();
})();

(function () {
  var videos = document.querySelectorAll(".shot video");
  if (!videos.length) return;
  var motion = window.matchMedia("(prefers-reduced-motion: reduce)");

  function syncMotion() {
    videos.forEach(function (video) {
      video.muted = true;
      if (motion.matches) {
        video.pause();
        return;
      }
      var pending = video.play();
      if (pending && pending.catch) pending.catch(function () {});
    });
  }

  syncMotion();
  if (motion.addEventListener) motion.addEventListener("change", syncMotion);
})();

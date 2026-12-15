(function () {
  var hint = document.getElementById("apk-hint");
  var radios = document.querySelectorAll('input[name="apk"]');
  var buttons = document.querySelectorAll("a.js-apk");
  if (!radios.length || !buttons.length) return;

  var githubRelease = null;
  var giteeRelease = null;
  var lookedUp = false;

  function versionOf(tag) {
    return tag.charAt(0) === "v" ? tag.slice(1) : tag;
  }

  function findAsset(release, suffix, host) {
    var assets = (release && release.assets) || [];
    var tag = release && release.tag_name;
    for (var i = 0; i < assets.length; i++) {
      var name = assets[i].name || "";
      if (name.slice(-suffix.length) !== suffix) continue;
      var url = assets[i].browser_download_url;
      if (!url && tag) url = host + "/releases/download/" + tag + "/" + name;
      if (url) return { name: name, url: url };
    }
    return null;
  }

  function latestTag() {
    if (githubRelease && githubRelease.tag_name) return githubRelease.tag_name;
    if (giteeRelease && giteeRelease.tag_name) return giteeRelease.tag_name;
    return "";
  }

  function chosen(suffix) {
    var tag = latestTag();
    var gitee = giteeRelease && giteeRelease.tag_name === tag
      ? findAsset(giteeRelease, suffix, "https://gitee.com/Gryvaen/FitnessPlan")
      : null;
    if (gitee) return { source: "Gitee", name: gitee.name, url: gitee.url };
    var github = githubRelease && githubRelease.tag_name === tag
      ? findAsset(githubRelease, suffix, "https://github.com/Gryvaen/FitnessPlan")
      : null;
    if (github) return { source: "GitHub", name: github.name, url: github.url };
    if (!tag) {
      var fallbackName = "FitnessPlan-2.8.3-" + suffix;
      var fallbackHost = suffix === "android-arm64-v8a.apk" ? "https://gitee.com" : "https://github.com";
      return {
        source: suffix === "android-arm64-v8a.apk" ? "Gitee" : "GitHub",
        name: fallbackName,
        url: fallbackHost + "/Gryvaen/FitnessPlan/releases/download/v2.8.3/" + fallbackName
      };
    }
    var name = "FitnessPlan-" + versionOf(tag) + "-" + suffix;
    return {
      source: "GitHub",
      name: name,
      url: "https://github.com/Gryvaen/FitnessPlan/releases/download/" + tag + "/" + name
    };
  }

  function sync() {
    var selected = document.querySelector('input[name="apk"]:checked') || radios[0];
    var asset = chosen(selected.value);
    var releases = "https://github.com/Gryvaen/FitnessPlan/releases/latest";
    buttons.forEach(function (button) {
      button.href = asset ? asset.url : releases;
    });
    if (!hint) return;
    if (!lookedUp) {
      hint.textContent = "正在查找最新版本";
      return;
    }
    if (!latestTag()) {
      hint.textContent = "暂时查不到最新版本，从 " + asset.source + " 下载 v2.8.3";
      return;
    }
    hint.textContent = "最新版本 " + latestTag() + "，从 " + asset.source + " 下载 " + asset.name;
  }

  radios.forEach(function (radio) {
    radio.addEventListener("change", sync);
  });

  function read(response) {
    return response.ok ? response.json() : null;
  }

  Promise.all([
    fetch("https://api.github.com/repos/Gryvaen/FitnessPlan/releases/latest").then(read).catch(function () { return null; }),
    fetch("https://gitee.com/api/v5/repos/Gryvaen/FitnessPlan/releases/latest").then(read).catch(function () { return null; })
  ]).then(function (results) {
    githubRelease = results[0] && results[0].tag_name ? results[0] : null;
    giteeRelease = results[1] && results[1].tag_name ? results[1] : null;
    lookedUp = true;
    sync();
  });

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

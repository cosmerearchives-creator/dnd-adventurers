package com.silverlight.dndadventurers;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import androidx.core.content.FileProvider;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import androidx.webkit.WebViewAssetLoader;

import java.io.File;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class MainActivity extends Activity {
    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private AlertDialog updateDialog;
    private boolean checking;
    private File pendingUpdate;
    private WebView game;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (android.os.Build.VERSION.SDK_INT >= 28) {
            getWindow().getAttributes().layoutInDisplayCutoutMode =
                    android.view.WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        }
        getWindow().addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        launchGame();
        hideSystemBars();
        checkForUpdate(false);
    }

    @Override
    protected void onResume() {
        super.onResume();
        hideSystemBars();
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideSystemBars();
    }

    // Full-screen immersive mode: the status and navigation bars stay hidden, so
    // swipes along the screen edges during play don't open Home or Recents. A swipe
    // in from an edge only shows the bars briefly.
    private void hideSystemBars() {
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        WindowInsetsControllerCompat controller =
                WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        controller.setSystemBarsBehavior(
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        controller.hide(WindowInsetsCompat.Type.systemBars());
    }

    @Override
    protected void onDestroy() {
        if (game != null) {
            game.destroy();
        }
        executor.shutdownNow();
        super.onDestroy();
    }

    private void checkForUpdate(boolean interactive) {
        if (interactive && updateDialog == null) {
            updateDialog = new AlertDialog.Builder(this)
                    .setTitle(getString(R.string.installed_version, BuildConfig.VERSION_NAME))
                    .setMessage(R.string.checking_for_update)
                    .setPositiveButton(android.R.string.ok, null)
                    .create();
            updateDialog.setOnDismissListener(dialog -> updateDialog = null);
            updateDialog.show();
        }
        if (checking) return;
        checking = true;
        executor.execute(() -> {
            try {
                File update = GitHubUpdates.downloadIfNewer(this);
                runOnUiThread(() -> {
                    if (isDestroyed() || isFinishing()) return;
                    checking = false;
                    pendingUpdate = update;
                    if (updateDialog != null) {
                        updateDialog.setMessage(getString(update == null ? R.string.up_to_date : R.string.update_ready));
                        if (update != null) {
                            updateDialog.getButton(AlertDialog.BUTTON_POSITIVE).setText(R.string.install_update);
                            updateDialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(view -> installUpdate());
                        }
                    } else if (update != null && !interactive) {
                        new AlertDialog.Builder(this)
                                .setMessage(R.string.update_ready)
                                .setPositiveButton(R.string.install_update, (dialog, which) -> installUpdate())
                                .setNegativeButton(android.R.string.cancel, null)
                                .show();
                    }
                });
            } catch (Exception error) {
                android.util.Log.w("DnDAdventurers", "GitHub update check failed", error);
                runOnUiThread(() -> {
                    checking = false;
                    if (!isDestroyed() && !isFinishing() && updateDialog != null) {
                        updateDialog.setMessage(getString(R.string.update_unavailable));
                    }
                });
            }
        });
    }

    private void installUpdate() {
        if (pendingUpdate == null) return;
        Intent install = new Intent(Intent.ACTION_VIEW);
        install.setDataAndType(FileProvider.getUriForFile(this,
                getPackageName() + ".updates", pendingUpdate), "application/vnd.android.package-archive");
        install.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        try {
            startActivity(install);
        } catch (ActivityNotFoundException | SecurityException error) {
            new AlertDialog.Builder(this).setMessage(R.string.update_failed)
                    .setPositiveButton(android.R.string.ok, null).show();
        }
    }

    private void launchGame() {
        game = new WebView(this);
        WebSettings settings = game.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setMediaPlaybackRequiresUserGesture(false);
        game.addJavascriptInterface(new GameNavigationBridge(), "DnDAndroid");
        game.setWebChromeClient(new WebChromeClient());
        WebViewAssetLoader loader = new WebViewAssetLoader.Builder()
                .addPathHandler("/assets/", new WebViewAssetLoader.AssetsPathHandler(this))
                .build();
        game.setWebViewClient(new WebViewClient() {
            @Override
            public android.webkit.WebResourceResponse shouldInterceptRequest(
                    WebView view, android.webkit.WebResourceRequest request) {
                return loader.shouldInterceptRequest(request.getUrl());
            }
        });
        setContentView(game);
        game.loadUrl("https://appassets.androidplatform.net/assets/game/index.html");
    }

    public final class GameNavigationBridge {
        @android.webkit.JavascriptInterface
        public void checkForUpdates() {
            runOnUiThread(() -> {
                if (!isDestroyed() && !isFinishing()) checkForUpdate(true);
            });
        }
    }
}

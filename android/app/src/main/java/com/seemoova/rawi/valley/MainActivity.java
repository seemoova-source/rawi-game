package com.seemoova.rawi.valley;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.widget.FrameLayout;
import android.view.WindowManager;
import android.util.Log;
import android.webkit.ConsoleMessage;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

public class MainActivity extends Activity {

    private static final String TAG = "RAWIWEB";
    private WebView web;
    private boolean reloadedForZeroSize = false;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            getWindow().setStatusBarColor(0xff0a0910);
            getWindow().setNavigationBarColor(0xff0a0910);
        }

        web = new WebView(this);
        web.setBackgroundColor(0xff0a0910);
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setAllowFileAccess(true);
        s.setAllowContentAccess(true);
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        s.setSupportZoom(false);
        s.setBuiltInZoomControls(false);
        s.setDisplayZoomControls(false);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setTextZoom(100);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN) {
            s.setAllowFileAccessFromFileURLs(true);
            s.setAllowUniversalAccessFromFileURLs(true);
        }

        web.setWebViewClient(new WebViewClient() {
            @Override
            public void onPageFinished(WebView view, String url) {
                Log.i(TAG, "onPageFinished " + url);
                view.evaluateJavascript(
                        "(function(){try{var s=document.createElement('style');" +
                        "s.textContent='html,body{overflow:hidden!important}" +
                        "*{scrollbar-width:none!important;-ms-overflow-style:none!important}" +
                        "::-webkit-scrollbar{width:0!important;height:0!important;display:none!important}';" +
                        "document.head.appendChild(s);}catch(e){}})()", null);
                if (view.getWidth() == 0 && !reloadedForZeroSize) {
                    // the page can finish loading before the window has been measured
                    reloadedForZeroSize = true;
                    Log.i(TAG, "zero-sized view after load, reloading once");
                    view.postDelayed(() -> view.loadUrl("file:///android_asset/index.html"), 800);
                }
                Log.i(TAG, "view size " + view.getWidth() + "x" + view.getHeight()
                        + " scale=" + view.getScale() + " density=" + getResources().getDisplayMetrics().density);
                view.evaluateJavascript(
                        "(function(){try{return JSON.stringify({title:document.title," +
                        "cards:document.querySelectorAll('.card').length," +
                        "openBtns:document.querySelectorAll('.card .openb').length," +
                        "iw:innerWidth,ih:innerHeight,dpr:devicePixelRatio," +
                        "dw:document.documentElement.clientWidth," +
                        "sw:screen.width,sh:screen.height," +
                        "vw:(window.visualViewport?window.visualViewport.width:0)," +
                        "vh2:(window.visualViewport?window.visualViewport.height:0)," +
                        "ua:navigator.userAgent});}catch(e){return 'probe-error:'+e;}})()",
                        value -> Log.i(TAG, "probe " + value));
            }

            @Override
            public void onReceivedError(WebView view, WebResourceRequest req, WebResourceError err) {
                Log.e(TAG, "onReceivedError " + req.getUrl() + " :: " + err.getDescription());
            }
        });

        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onConsoleMessage(ConsoleMessage m) {
                Log.i(TAG, "console " + m.messageLevel() + " " + m.message() + " @" + m.lineNumber());
                return true;
            }
        });

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
            WebView.setWebContentsDebuggingEnabled(true);
        }

        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(0xff0a0910);
        root.addView(web, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        setContentView(root);
        web.post(new Runnable() {
            @Override
            public void run() {
                web.requestLayout();
            }
        });

        hideSystemUi();

        if (savedInstanceState != null) {
            web.restoreState(savedInstanceState);
        } else {
            web.loadUrl(gameUrl(getIntent()));
        }
    }

    /** The page URL, with an optional in-app route from the launch intent
     *  (adb: am start -n ... --es rawihash "play=wadi&1"). Used by the automated
     *  screenshot run to open one novel straight from its first chapter. */
    private String gameUrl(android.content.Intent intent) {
        String hash = intent != null ? intent.getStringExtra("rawihash") : null;
        if (hash == null || hash.length() == 0) return "file:///android_asset/index.html";
        return "file:///android_asset/index.html#" + hash;
    }

    @Override
    protected void onNewIntent(android.content.Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        String hash = intent != null ? intent.getStringExtra("rawihash") : null;
        if (hash != null && hash.length() > 0) {
            web.loadUrl("file:///android_asset/index.html#" + hash);
        }
    }

    private void hideSystemUi() {
        View decor = getWindow().getDecorView();
        decor.setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                        | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                        | View.SYSTEM_UI_FLAG_FULLSCREEN
                        | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideSystemUi();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        web.saveState(outState);
    }

    @Override
    protected void onPause() {
        super.onPause();
        web.onPause();
        web.pauseTimers();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
        web.resumeTimers();
        hideSystemUi();
    }

    @Override
    public void onBackPressed() {
        finish();
    }
}

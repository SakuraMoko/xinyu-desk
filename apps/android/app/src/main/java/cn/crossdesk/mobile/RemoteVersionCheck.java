package cn.crossdesk.mobile;

import org.json.JSONObject;
import java.util.function.Consumer;

/** One check per desktop session. State and completion callbacks run on main. */
final class RemoteVersionCheck {
    static final String NOTICE = "被控端版本过低，请升级到最新版本。";
    interface Cancellation { void cancel(); }
    interface Fetcher { Cancellation fetch(Consumer<byte[]> completion); }

    private final Fetcher fetcher;
    private final Runnable notify;
    private boolean connected, receivedHostInfo, attempted;
    private String version = "";
    private long generation;
    private Cancellation request;

    RemoteVersionCheck(Runnable notify) { this(completion -> () -> {}, notify); }
    RemoteVersionCheck(Fetcher fetcher, Runnable notify) {
        this.fetcher = fetcher;
        this.notify = notify;
    }

    void connected() { connected = true; check(); }

    void hostInfo(JSONObject info) {
        receivedHostInfo = true;
        Object value = info.opt("app_version");
        version = value instanceof String && NativeSession.nValidAppVersion((String)value)
                ? (String)value : "";
        check();
    }

    private void check() {
        if (!connected || !receivedHostInfo || attempted) return;
        attempted = true;
        // iOS treats missing/invalid peer versions as legacy, without a request.
        if (version.isEmpty()) { notify.run(); return; }
        long currentGeneration = generation;
        String currentVersion = version;
        request = fetcher.fetch(data -> {
            if (generation != currentGeneration || !connected) return;
            request = null;
            if (data != null && NativeSession.nHasAppUpdate(currentVersion, data)) notify.run();
        });
    }

    void reset() {
        ++generation;
        connected = receivedHostInfo = attempted = false;
        version = "";
        if (request != null) request.cancel();
        request = null;
    }

}

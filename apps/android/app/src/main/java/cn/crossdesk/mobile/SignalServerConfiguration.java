package cn.crossdesk.mobile;

import java.util.Map;

final class SignalServerConfiguration {
    static final SignalServerConfiguration PRESET =
            new SignalServerConfiguration("desk.dianchuang.club", 443);
    static final SignalServerConfiguration OFFICIAL =
            new SignalServerConfiguration("api.crossdesk.cn", 9099);

    final String host;
    final int port;

    private SignalServerConfiguration(String host, int port) {
        this.host = host;
        this.port = port;
    }

    static SignalServerConfiguration load(Map<String, ?> preferences) {
        if (!(preferences.get("host") instanceof String host)
                || !(preferences.get("port") instanceof Integer port)
                || !validHost(host) || port < 1 || port > 65535) {
            return PRESET;
        }
        return new SignalServerConfiguration(host, port);
    }

    static boolean validHost(String host) {
        return host.length() <= 253 && host.matches("[A-Za-z0-9.-]+")
                && !host.startsWith(".") && !host.endsWith(".");
    }
}

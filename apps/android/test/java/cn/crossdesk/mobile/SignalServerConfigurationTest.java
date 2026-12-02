package cn.crossdesk.mobile;

import java.util.Map;

public final class SignalServerConfigurationTest {
    public static void main(String[] args) {
        expect(Map.of(), "desk.dianchuang.club", 443);
        expect(Map.of("host", "my-server.example"), "desk.dianchuang.club", 443);
        expect(Map.of("port", 9099), "desk.dianchuang.club", 443);
        expect(Map.of("host", "api.crossdesk.cn", "port", 9099), "api.crossdesk.cn", 9099);
        expect(Map.of("host", "my-server.example", "port", 8443), "my-server.example", 8443);
        expect(Map.of("host", "https://my-server.example", "port", 8443), "desk.dianchuang.club", 443);
        expect(Map.of("host", "my-server.example", "port", 65536), "desk.dianchuang.club", 443);
        expect(Map.of("host", "my-server.example", "port", "8443"), "desk.dianchuang.club", 443);
        System.out.println("Passed 8 saved signal configuration cases");
    }

    private static void expect(Map<String, ?> saved, String host, int port) {
        SignalServerConfiguration endpoint = SignalServerConfiguration.load(saved);
        if (!endpoint.host.equals(host) || endpoint.port != port) {
            throw new AssertionError("Expected " + host + ":" + port + " for " + saved);
        }
    }
}

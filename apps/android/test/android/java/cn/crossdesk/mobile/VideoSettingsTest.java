package cn.crossdesk.mobile;

import android.content.SharedPreferences;
import androidx.test.platform.app.InstrumentationRegistry;
import org.junit.Test;
import static org.junit.Assert.*;

public class VideoSettingsTest {
    private final RemoteVideoSettings.Values first=new RemoteVideoSettings.Values(1,30,2),second=new RemoteVideoSettings.Values(0,60,1);
    private void same(RemoteVideoSettings.Values expected,RemoteVideoSettings.Values actual){assertEquals(expected.quality,actual.quality);assertEquals(expected.frameRate,actual.frameRate);assertEquals(expected.preference,actual.preference);}

    @Test public void firstConnectionUsesBalancedAt30FpsAndKeepsAnExplicitPreference(){
        SharedPreferences preferences=InstrumentationRegistry.getInstrumentation().getTargetContext()
                .getSharedPreferences("video-settings-test",0);
        preferences.edit().clear().commit();
        try {
            same(new RemoteVideoSettings.Values(1,30,2),
                    RemoteVideoSettings.restore(preferences,1920).selection);
            same(new RemoteVideoSettings.Values(0,30,2),
                    RemoteVideoSettings.restore(preferences,1280).selection);
            for(int preference:new int[]{0,1,2}){
                preferences.edit().putInt("videoPreference",preference).commit();
                same(new RemoteVideoSettings.Values(1,30,preference),
                        RemoteVideoSettings.restore(preferences,1920).selection);
                assertEquals(preference,preferences.getInt("videoPreference",-1));
            }
            RemoteVideoSettings.Values high=new RemoteVideoSettings.Values(2,60,1);
            RemoteVideoSettings.saveManualSelection(preferences,0,high);
            same(new RemoteVideoSettings.Values(2,30,2),RemoteVideoSettings.restore(preferences,1280).selection);
            RemoteVideoSettings.saveManualSelection(preferences,1,high);
            RemoteVideoSettings.saveManualSelection(preferences,2,high);
            same(high,RemoteVideoSettings.restore(preferences,1280).selection);
        } finally {
            preferences.edit().clear().commit();
        }
    }

    @Test public void acknowledgementCommitsAndRejectionRollsBack(){
        RemoteVideoSettings state=new RemoteVideoSettings(1);state.setSupported(true);long id=state.begin(first);assertTrue(state.pending);same(new RemoteVideoSettings.Values(1,30,1),state.applied);
        state.receive(first,id,true);same(first,state.selection);assertFalse(state.pending);assertFalse(state.failed);state.expire(id);assertFalse(state.failed);
        id=state.begin(second);state.receive(second,id,false);same(first,state.selection);assertTrue(state.failed);state.begin(second);assertFalse(state.failed);
    }

    @Test public void timeoutLateReplyAndCapabilityLoss(){
        RemoteVideoSettings state=new RemoteVideoSettings(1);state.setSupported(true);long id=state.begin(first);state.expire(id);assertTrue(state.failed);same(new RemoteVideoSettings.Values(1,30,1),state.selection);
        state.receive(first,id,true);same(first,state.selection);assertFalse(state.failed);
        id=state.begin(second);state.setSupported(false);state.receive(second,id,true);state.expire(id);same(first,state.selection);assertFalse(state.failed);assertFalse(state.pending);
    }

}

package com.godot.game;

import android.app.Activity;
import android.content.SharedPreferences;
import java.util.UUID;
import com.google.android.gms.ads.rewardedinterstitial.*;
import android.os.Handler;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;
import com.google.android.gms.ads.*;
import com.google.android.gms.ads.interstitial.*;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/** Test ads only. All SDK calls run on the Android UI thread. */
public final class JellyChuteAdMob extends GodotPlugin {
    private static final String UNIT = "ca-app-pub-3940256099942544/1033173712";
    private static final String REWARDED_UNIT = "ca-app-pub-3940256099942544/5354046379";
    private RewardedInterstitialAd rewardedAd;
    private volatile boolean rewardedReady;
    private boolean rewardedLoading;
    private long rewardedLoadedAt;
    private volatile int rewardedImpressions;
    private volatile String pendingReward = "";
    private SharedPreferences rewardStore;
    private final Handler main = new Handler(Looper.getMainLooper());
    private InterstitialAd ad;
    private volatile boolean ready, active;
    private volatile int impressions;
    private boolean initialized, initializing, loading, destroyed;
    private long loadedAt;
    private boolean soundEnabled = true;
    private ConsentInformation consentInformation;
    private boolean privacyUpdating;
    private int privacyGeneration;
    private long nextPrivacyAttemptAt;
    private volatile boolean privacyReady, privacyOptionsRequired, privacyFormActive;

    // The same child protections apply to every player, without collecting age.
    static RequestConfiguration childRequestConfiguration() {
        return MobileAds.getRequestConfiguration().toBuilder()
            .setAgeRestrictedTreatment(AgeRestrictedTreatment.CHILD)
            .setMaxAdContentRating(RequestConfiguration.MAX_AD_CONTENT_RATING_G)
            .setPublisherPrivacyPersonalizationState(
                RequestConfiguration.PublisherPrivacyPersonalizationState.DISABLED)
            .build();
    }
    private void configureChildPrivacy() {
        MobileAds.setRequestConfiguration(childRequestConfiguration());
        MobileAds.putPublisherFirstPartyIdEnabled(false);
    }
    private boolean privacyAllowsAds() {
        return privacyReady && !privacyFormActive && !destroyed;
    }
    private void refreshPrivacyState() {
        privacyReady = consentInformation != null && consentInformation.canRequestAds();
        privacyOptionsRequired = consentInformation != null
            && consentInformation.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }
    private boolean usesGoogleDemoAds(Activity a) {
        try {
            android.content.pm.ApplicationInfo info = a.getPackageManager().getApplicationInfo(
                a.getPackageName(), android.content.pm.PackageManager.GET_META_DATA);
            String appId = info.metaData == null ? null
                : info.metaData.getString("com.google.android.gms.ads.APPLICATION_ID");
            return JellyChuteAdMode.usesGoogleDemoIds(appId, UNIT, REWARDED_UNIT);
        } catch (android.content.pm.PackageManager.NameNotFoundException error) {
            Log.w("JellyChuteAdMob", "Cannot verify demo application ID; using UMP", error);
            return false;
        }
    }
    private void preparePrivacy(Activity a) {
        if (privacyUpdating || destroyed || SystemClock.elapsedRealtime() < nextPrivacyAttemptAt) return;
        configureChildPrivacy();
        // Demo units are not linked to a publisher account or production CMP.
        // Never use a debug-build flag or an error fallback to permit real ads.
        if (usesGoogleDemoAds(a)) {
            privacyReady = true;
            privacyOptionsRequired = false;
            Log.i("JellyChuteAdMob", "Official Google demo ads; child protections enabled");
            prepare();
            return;
        }
        privacyUpdating = true;
        nextPrivacyAttemptAt = SystemClock.elapsedRealtime() + 60000;
        if (consentInformation == null) {
            consentInformation = UserMessagingPlatform.getConsentInformation(a);
        }
        ConsentRequestParameters parameters = new ConsentRequestParameters.Builder()
            .setTagForUnderAgeOfConsent(true)
            .build();
        consentInformation.requestConsentInfoUpdate(a, parameters, () -> {
            privacyUpdating = false;
            if (!usable(a)) return;
            // Under-age treatment suppresses the adult consent solicitation.
            refreshPrivacyState();
            if (privacyReady) { prepare(); prepareRewardedOnMain(); }
        }, error -> {
            privacyUpdating = false;
            privacyReady = false;
            Log.w("JellyChuteAdMob", "Privacy update failed; ads stay disabled: " + error.getMessage());
        });
    }
    @UsedByGodot public boolean isPrivacyOptionsRequired() { return privacyOptionsRequired; }
    @UsedByGodot public boolean isPrivacyFormActive() { return privacyFormActive; }
    @UsedByGodot public void showPrivacyOptions() {
        main.post(() -> {
            Activity a = getActivity();
            if (!usable(a) || active || privacyFormActive || !privacyOptionsRequired) return;
            privacyGeneration++;
            privacyFormActive = true;
            privacyReady = false;
            // Never reuse a cached advertisement after privacy choices change.
            ad = null; ready = false; rewardedAd = null; rewardedReady = false;
            UserMessagingPlatform.showPrivacyOptionsForm(a, error -> {
                privacyFormActive = false;
                if (!usable(a)) return;
                if (error != null) Log.w("JellyChuteAdMob", error.getMessage());
                configureChildPrivacy();
                refreshPrivacyState();
                if (privacyReady) { prepare(); prepareRewardedOnMain(); }
            });
        });
    }
    public JellyChuteAdMob(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "JellyChuteAdMob"; }
    @UsedByGodot public void setSoundEnabled(boolean enabled) {
        main.post(() -> {
            if (destroyed) return;
            soundEnabled = enabled;
            // The SDK rejects mute changes before initialization completes.
            if (initialized) MobileAds.setAppMuted(!soundEnabled);
        });
    }
    @UsedByGodot public boolean isAdReady() {
        return privacyAllowsAds() && ready && SystemClock.elapsedRealtime() - loadedAt < 3600000;
    }
    @UsedByGodot public boolean isFlowActive() { return active; }
    @UsedByGodot public int getImpressionCount() { return impressions; }
    private boolean usable(Activity a) {
        return !destroyed && a != null && !a.isFinishing() && !a.isDestroyed();
    }
    @UsedByGodot public void prepareAd() { main.post(this::prepare); }
    private void prepare() {
        Activity a = getActivity();
        if (!usable(a) || active || loading || initializing || privacyFormActive) return;
        if (!privacyAllowsAds()) { preparePrivacy(a); return; }
        if (!initialized) {
            initializing = true;
            MobileAds.initialize(a, status -> main.post(() -> {
                initializing = false;
                if (!usable(a)) return;
                initialized = true;
                MobileAds.setAppMuted(!soundEnabled);
                prepare(); prepareRewardedOnMain();
            }));
            return;
        }
        if (isAdReady()) return;
        ad = null; ready = false; loading = true;
        final int generation = privacyGeneration;
        InterstitialAd.load(a, UNIT, new AdRequest.Builder().build(), new InterstitialAdLoadCallback() {
            @Override public void onAdLoaded(InterstitialAd value) {
                loading = false;
                if (!privacyAllowsAds() || generation != privacyGeneration) return;
                ad = value; loadedAt = SystemClock.elapsedRealtime(); ready = true;
            }
            @Override public void onAdFailedToLoad(LoadAdError error) {
                loading = false; ready = false; ad = null;
                Log.w("JellyChuteAdMob", error.toString());
            }
        });
    }
    @UsedByGodot public void showAd() {
        active = true;
        main.post(() -> {
            Activity a = getActivity();
            if (!usable(a) || !isAdReady() || ad == null) { active = false; return; }
            InterstitialAd showing = ad;
            ad = null; ready = false;
            showing.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override public void onAdShowedFullScreenContent() { impressions++; }
                @Override public void onAdDismissedFullScreenContent() { active = false; prepare(); }
                @Override public void onAdFailedToShowFullScreenContent(AdError error) {
                    Log.w("JellyChuteAdMob", error.toString()); active = false; prepare();
                }
            });
            try { showing.show(a); }
            catch (RuntimeException error) { active = false; Log.w("JellyChuteAdMob", "Show failed", error); }
        });
    }
    @UsedByGodot public void prepareRewarded() { main.post(this::prepareRewardedOnMain); }
    @UsedByGodot public boolean isRewardedReady() {
        return privacyAllowsAds() && rewardedReady && pendingReward.isEmpty()
            && SystemClock.elapsedRealtime() - rewardedLoadedAt < 3600000;
    }
    @UsedByGodot public int getRewardedImpressionCount() { return rewardedImpressions; }
    @UsedByGodot public String getPendingRewardId() { return pendingReward; }
    @UsedByGodot public void acknowledgeReward(String id) {
        main.post(() -> {
            if (pendingReward.equals(id) && rewardStore != null
                    && rewardStore.edit().remove("pending").commit()) {
                pendingReward = "";
                prepareRewardedOnMain();
            }
        });
    }
    private void prepareRewardedOnMain() {
        Activity a = getActivity();
        if (!usable(a)) return;
        if (rewardStore == null) {
            rewardStore = a.getSharedPreferences("jellychute_ad_rewards", 0);
            pendingReward = rewardStore.getString("pending", "");
        }
        if (!privacyAllowsAds()) { prepare(); return; }
        if (!initialized) { prepare(); return; }
        if (active || rewardedLoading || isRewardedReady() || !pendingReward.isEmpty()) return;
        rewardedAd = null; rewardedReady = false; rewardedLoading = true;
        final int generation = privacyGeneration;
        RewardedInterstitialAd.load(a, REWARDED_UNIT, new AdRequest.Builder().build(),
            new RewardedInterstitialAdLoadCallback() {
                @Override public void onAdLoaded(RewardedInterstitialAd value) {
                    rewardedLoading = false;
                    if (!privacyAllowsAds() || generation != privacyGeneration) return;
                    rewardedAd = value; rewardedLoadedAt = SystemClock.elapsedRealtime(); rewardedReady = true;
                }
                @Override public void onAdFailedToLoad(LoadAdError error) {
                    rewardedLoading = false; rewardedReady = false; rewardedAd = null;
                    Log.w("JellyChuteAdMob", error.toString());
                }
            });
    }
    @UsedByGodot public void showRewarded() {
        active = true;
        main.post(() -> {
            Activity a = getActivity();
            if (!usable(a) || !isRewardedReady() || rewardedAd == null) { active = false; return; }
            RewardedInterstitialAd showing = rewardedAd;
            rewardedAd = null; rewardedReady = false;
            final String rewardId = UUID.randomUUID().toString();
            final boolean[] earned = {false};
            showing.setFullScreenContentCallback(new FullScreenContentCallback() {
                @Override public void onAdShowedFullScreenContent() { rewardedImpressions++; }
                @Override public void onAdDismissedFullScreenContent() { active = false; prepareRewardedOnMain(); }
                @Override public void onAdFailedToShowFullScreenContent(AdError error) {
                    Log.w("JellyChuteAdMob", error.toString()); active = false; prepareRewardedOnMain();
                }
            });
            try {
                showing.show(a, item -> {
                    if (earned[0]) return;
                    earned[0] = true;
                    // Durable outbox: Godot acknowledges only after its atomic wallet save.
                    rewardStore.edit().putString("pending", rewardId).commit();
                    pendingReward = rewardId;
                });
            } catch (RuntimeException error) {
                active = false; Log.w("JellyChuteAdMob", "Rewarded show failed", error);
            }
        });
    }
    @Override public void onMainDestroy() {
        main.post(() -> { destroyed = true; privacyReady = false; privacyFormActive = false; rewardedAd = null; rewardedReady = false; ad = null; ready = false; active = false; });
    }
}

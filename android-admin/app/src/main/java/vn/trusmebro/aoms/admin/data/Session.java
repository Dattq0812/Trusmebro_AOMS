package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;

import java.nio.charset.StandardCharsets;
import java.security.KeyStore;

import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Stores the JWT encrypted with an Android Keystore key (AES-GCM). */
public final class Session {
    private static final String KEY_ALIAS = "aoms_session";
    private static final String PREF_TOKEN = "token";
    private static final String PREF_HO_TEN = "ho_ten";
    private static final String PREF_VAI_TRO = "vai_tro";

    public static final String QUAN_LY = "QUAN_LY";
    public static final String KY_THUAT = "KY_THUAT";

    private final SharedPreferences prefs;

    public Session(Context context) {
        prefs = context.getApplicationContext().getSharedPreferences("session", Context.MODE_PRIVATE);
    }

    public void save(String token, String hoTen, String vaiTro) throws Exception {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE, key());
        byte[] encrypted = cipher.doFinal(token.getBytes(StandardCharsets.UTF_8));
        String value = Base64.encodeToString(cipher.getIV(), Base64.NO_WRAP) + ":"
                + Base64.encodeToString(encrypted, Base64.NO_WRAP);
        prefs.edit().putString(PREF_TOKEN, value).putString(PREF_HO_TEN, hoTen)
                .putString(PREF_VAI_TRO, vaiTro).apply();
    }

    /** Returns null when logged out or when the stored token cannot be decrypted. */
    public String token() {
        String value = prefs.getString(PREF_TOKEN, null);
        if (value == null) {
            return null;
        }
        try {
            String[] parts = value.split(":", 2);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, key(),
                    new GCMParameterSpec(128, Base64.decode(parts[0], Base64.NO_WRAP)));
            return new String(cipher.doFinal(Base64.decode(parts[1], Base64.NO_WRAP)), StandardCharsets.UTF_8);
        } catch (Exception e) {
            clear();
            return null;
        }
    }

    public String hoTen() {
        return prefs.getString(PREF_HO_TEN, "");
    }

    /** QUAN_LY or KY_THUAT; sessions saved before roles existed were managers. */
    public String vaiTro() {
        return prefs.getString(PREF_VAI_TRO, QUAN_LY);
    }

    public void clear() {
        prefs.edit().clear().apply();
    }

    private static SecretKey key() throws Exception {
        KeyStore keyStore = KeyStore.getInstance("AndroidKeyStore");
        keyStore.load(null);
        if (keyStore.containsAlias(KEY_ALIAS)) {
            return (SecretKey) keyStore.getKey(KEY_ALIAS, null);
        }
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(KEY_ALIAS,
                KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build());
        return generator.generateKey();
    }
}

package com.vetcare.util;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.HexFormat;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

/**
 * Hashing de contraseñas con PBKDF2 y migración de hashes SHA-256 heredados.
 */
public final class PasswordUtil {

    private static final int ITERATIONS = 210_000;
    private static final int SALT_BYTES = 16;
    private static final int KEY_BITS = 256;
    private static final SecureRandom RANDOM = new SecureRandom();

    private PasswordUtil() {
    }

    public static String hash(String plainText) {
        if (plainText == null) {
            throw new IllegalArgumentException("La contraseña es obligatoria.");
        }
        byte[] salt = new byte[SALT_BYTES];
        RANDOM.nextBytes(salt);
        byte[] derived = derive(plainText, salt, ITERATIONS);
        return "pbkdf2-sha256$" + ITERATIONS + "$" + HexFormat.of().formatHex(salt)
                + "$" + HexFormat.of().formatHex(derived);
    }

    /**
     * Compatibilidad temporal para autenticar y migrar hashes SHA-256
     * existentes.
     */
    public static String sha256(String plainText) {
        if (plainText == null) {
            return "";
        }
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256")
                    .digest(plainText.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            throw new IllegalStateException("No se pudo calcular SHA-256", e);
        }
    }

    public static boolean verify(String plainText, String storedHash) {
        if (plainText == null || storedHash == null) {
            return false;
        }
        String[] parts = storedHash.split("\\$", -1);
        if (parts.length == 4 && "pbkdf2-sha256".equals(parts[0])) {
            try {
                int iterations = Integer.parseInt(parts[1]);
                byte[] salt = HexFormat.of().parseHex(parts[2]);
                byte[] expected = HexFormat.of().parseHex(parts[3]);
                return iterations >= 100_000 && iterations <= 1_000_000
                        && MessageDigest.isEqual(expected, derive(plainText, salt, iterations));
            } catch (IllegalArgumentException e) {
                return false;
            }
        }
        // Las filas antiguas del script semilla contienen SHA-256 hexadecimal.
        return storedHash.matches("(?i)[0-9a-f]{64}")
                && MessageDigest.isEqual(storedHash.trim().toLowerCase(java.util.Locale.ROOT).getBytes(StandardCharsets.US_ASCII),
                        sha256(plainText).getBytes(StandardCharsets.US_ASCII));
    }

    public static boolean needsUpgrade(String storedHash) {
        return storedHash != null && !storedHash.startsWith("pbkdf2-sha256$");
    }

    private static byte[] derive(String password, byte[] salt, int iterations) {
        PBEKeySpec spec = new PBEKeySpec(password.toCharArray(), salt, iterations, KEY_BITS);
        try {
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).getEncoded();
        } catch (Exception e) {
            throw new IllegalStateException("PBKDF2WithHmacSHA256 no está disponible", e);
        } finally {
            spec.clearPassword();
        }
    }
}

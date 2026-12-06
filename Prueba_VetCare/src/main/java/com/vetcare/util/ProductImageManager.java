package com.vetcare.util;

import javafx.scene.image.Image;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

/**
 * Gestor centralizado de imágenes de productos usando rutas relativas portables
 * dentro de {@code imagenes_productos/}.
 */
public final class ProductImageManager {

    public static final String IMAGES_DIR = "imagenes_productos";
    public static final String DEFAULT_IMAGE_NAME = "sin_imagen.png";
    public static final String DEFAULT_IMAGE_RELATIVE = IMAGES_DIR + "/" + DEFAULT_IMAGE_NAME;
    private static final String FALLBACK_RESOURCE = "/images/" + DEFAULT_IMAGE_NAME;

    private static final Set<String> ALLOWED_EXTENSIONS = Set.of("jpg", "jpeg", "png");
    private static final DateTimeFormatter TS_FMT = DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss");

    private ProductImageManager() {
    }

    /**
     * Garantiza que la carpeta relativa {@code imagenes_productos} exista.
     */
    public static Path asegurarDirectorio() throws IOException {
        Path dir = Path.of(IMAGES_DIR);
        if (!Files.exists(dir)) {
            Files.createDirectories(dir);
        }
        Path defaultImg = dir.resolve(DEFAULT_IMAGE_NAME);
        if (!Files.exists(defaultImg)) {
            try (InputStream is = ProductImageManager.class.getResourceAsStream(FALLBACK_RESOURCE)) {
                if (is != null) {
                    Files.copy(is, defaultImg, StandardCopyOption.REPLACE_EXISTING);
                }
            }
        }
        return dir;
    }

    /**
     * Valida la extensión (JPG, JPEG o PNG), copia el archivo seleccionado a
     * {@code imagenes_productos/} con un nombre único y devuelve la ruta relativa
     * normalizada con barras diagonales (ej. {@code imagenes_productos/prod_...png}).
     */
    public static String guardarImagenProducto(File archivoOrigen) throws IOException {
        if (archivoOrigen == null || !archivoOrigen.exists() || !archivoOrigen.isFile()) {
            throw new IOException("El archivo de imagen seleccionado no existe.");
        }

        String ext = obtenerExtension(archivoOrigen.getName());
        if (!ALLOWED_EXTENSIONS.contains(ext)) {
            throw new IOException("Formato no permitido. Solo se aceptan imágenes JPG, JPEG o PNG.");
        }

        Path dir = asegurarDirectorio();
        String nombreUnico = "prod_" + TS_FMT.format(LocalDateTime.now())
                + "_" + UUID.randomUUID().toString().substring(0, 8) + "." + ext;
        Path destino = dir.resolve(nombreUnico);

        Files.copy(archivoOrigen.toPath(), destino, StandardCopyOption.REPLACE_EXISTING);
        return IMAGES_DIR + "/" + nombreUnico;
    }

    /**
     * Elimina de disco una imagen anterior perteneciente a {@code imagenes_productos/},
     * protegiendo siempre la imagen predeterminada {@code sin_imagen.png}.
     */
    public static void eliminarImagenAnterior(String rutaRelativa) {
        if (rutaRelativa == null || rutaRelativa.isBlank()) {
            return;
        }
        String normalizada = rutaRelativa.replace("\\", "/").trim();
        if (normalizada.equalsIgnoreCase(DEFAULT_IMAGE_RELATIVE)
                || normalizada.endsWith("/" + DEFAULT_IMAGE_NAME)) {
            return;
        }
        try {
            Path dirAbs = Path.of(IMAGES_DIR).toAbsolutePath().normalize();
            Path target = Path.of(normalizada).toAbsolutePath().normalize();
            if (target.startsWith(dirAbs) && Files.exists(target) && Files.isRegularFile(target)) {
                Files.deleteIfExists(target);
            }
        } catch (IOException ignored) {
            // No bloquear la operación principal si el archivo estaba en uso
        }
    }

    /**
     * Carga la imagen del producto desde su ruta relativa o devuelve {@code sin_imagen.png}
     * si no tiene imagen asignada o el archivo no existe.
     */
    public static Image cargarImagen(String rutaRelativa, double width, double height) {
        if (rutaRelativa != null && !rutaRelativa.isBlank()) {
            Path p = Path.of(rutaRelativa.replace("\\", "/").trim());
            if (Files.exists(p) && Files.isRegularFile(p)) {
                Image img = new Image(p.toUri().toString(), width, height, true, true, false);
                if (!img.isError()) {
                    return img;
                }
            }
        }
        return cargarImagenPredeterminada(width, height);
    }

    /**
     * Carga la previsualización directa de un archivo local antes de guardarlo.
     */
    public static Image cargarPreviewArchivo(File archivo, double width, double height) {
        if (archivo != null && archivo.exists() && archivo.isFile()) {
            Image img = new Image(archivo.toURI().toString(), width, height, true, true, false);
            if (!img.isError()) {
                return img;
            }
        }
        return cargarImagenPredeterminada(width, height);
    }

    public static Image cargarImagenPredeterminada(double width, double height) {
        Path localDefault = Path.of(DEFAULT_IMAGE_RELATIVE);
        if (Files.exists(localDefault) && Files.isRegularFile(localDefault)) {
            Image img = new Image(localDefault.toUri().toString(), width, height, true, true, false);
            if (!img.isError()) {
                return img;
            }
        }
        InputStream stream = ProductImageManager.class.getResourceAsStream(FALLBACK_RESOURCE);
        if (stream != null) {
            return new Image(stream, width, height, true, true);
        }
        return null;
    }

    public static boolean tieneImagenPersonalizada(String rutaRelativa) {
        if (rutaRelativa == null || rutaRelativa.isBlank()) {
            return false;
        }
        String norm = rutaRelativa.replace("\\", "/").trim();
        return !norm.equalsIgnoreCase(DEFAULT_IMAGE_RELATIVE) && !norm.endsWith("/" + DEFAULT_IMAGE_NAME);
    }

    private static String obtenerExtension(String fileName) {
        int idx = fileName.lastIndexOf('.');
        if (idx < 0 || idx == fileName.length() - 1) {
            return "";
        }
        return fileName.substring(idx + 1).toLowerCase(Locale.ROOT);
    }
}

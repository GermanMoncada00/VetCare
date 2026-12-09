package com.vetcare.util;

import javafx.scene.Scene;
import javafx.scene.control.Dialog;
import javafx.scene.image.Image;
import javafx.scene.image.ImageView;
import javafx.stage.Stage;
import javafx.stage.Window;

import java.io.InputStream;
import java.net.URL;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Utilidad centralizada para aplicar el logotipo oficial de Vet-Care como ícono
 * en la ventana principal, ventanas emergentes (Alert, Dialog, TextInputDialog)
 * y componentes visuales de marca.
 */
public final class AppIconUtil {

    private static final String[] ICON_PATHS = {
        "/images/vetcare-icon-16.png",
        "/images/vetcare-icon-32.png",
        "/images/vetcare-icon-64.png",
        "/images/vetcare-icon-128.png",
        "/images/vetcare-icon-256.png"
    };
    private static final String ICON_RESOURCE = "/images/vetcare-icon.png";
    private static final String FULL_LOGO_RESOURCE = "/images/vetcare-logo.png";
    private static final String CSS_PATH = "/styles/material-vetcare.css";

    private static volatile Stage primaryStage;
    private static List<Image> cachedIcons;
    private static String cachedCssUrl;

    private AppIconUtil() {
    }

    public static void setPrimaryStage(Stage stage) {
        primaryStage = stage;
        aplicarIcono(stage);
    }

    public static Stage getPrimaryStage() {
        return primaryStage;
    }

    /**
     * Devuelve la lista inmutable de íconos Vet-Care en múltiples resoluciones
     * para una renderización nítida en barras de título y barra de tareas.
     */
    public static synchronized List<Image> getAppIcons() {
        if (cachedIcons == null) {
            List<Image> icons = new ArrayList<>();
            for (String path : ICON_PATHS) {
                try (InputStream is = AppIconUtil.class.getResourceAsStream(path)) {
                    if (is != null) {
                        Image img = new Image(is);
                        if (!img.isError()) {
                            icons.add(img);
                        }
                    }
                } catch (Exception ignored) {
                }
            }
            if (icons.isEmpty()) {
                try (InputStream is = AppIconUtil.class.getResourceAsStream(ICON_RESOURCE)) {
                    if (is != null) {
                        Image img = new Image(is);
                        if (!img.isError()) {
                            icons.add(img);
                        }
                    }
                } catch (Exception ignored) {
                }
            }
            cachedIcons = Collections.unmodifiableList(icons);
        }
        return cachedIcons;
    }

    public static void aplicarIcono(Stage stage) {
        if (stage == null) {
            return;
        }
        List<Image> icons = getAppIcons();
        if (!icons.isEmpty()) {
            stage.getIcons().setAll(icons);
        }
    }

    public static void aplicarIcono(Window window) {
        if (window instanceof Stage stage) {
            aplicarIcono(stage);
        }
    }

    /**
     * Configura una ventana emergente (Dialog, Alert, TextInputDialog, etc.)
     * asignándole el ícono de Vet-Care, propietario principal si está visible y
     * la hoja de estilos de la aplicación.
     */
    public static void configurarDialogo(Dialog<?> dialog) {
        configurarDialogo(dialog, primaryStage);
    }

    public static void configurarDialogo(Dialog<?> dialog, Window owner) {
        if (dialog == null) {
            return;
        }

        if (dialog.getOwner() == null && owner != null && owner.isShowing()) {
            dialog.initOwner(owner);
        }

        String cssUrl = getCssUrl();
        if (cssUrl != null && !dialog.getDialogPane().getStylesheets().contains(cssUrl)) {
            dialog.getDialogPane().getStylesheets().add(cssUrl);
        }

        aplicarIconoEnEscena(dialog.getDialogPane().getScene());
        dialog.getDialogPane().sceneProperty().addListener((obs, oldScene, newScene) -> aplicarIconoEnEscena(newScene));
    }

    private static void aplicarIconoEnEscena(Scene scene) {
        if (scene == null) {
            return;
        }
        aplicarIcono(scene.getWindow());
        scene.windowProperty().addListener((obs, oldWin, newWin) -> aplicarIcono(newWin));
    }

    private static String getCssUrl() {
        if (cachedCssUrl == null) {
            URL url = AppIconUtil.class.getResource(CSS_PATH);
            if (url != null) {
                cachedCssUrl = url.toExternalForm();
            }
        }
        return cachedCssUrl;
    }

    public static ImageView crearIconoApp(double size) {
        return crearImageView(ICON_RESOURCE, size);
    }

    public static ImageView crearLogoCompleto(double size) {
        return crearImageView(FULL_LOGO_RESOURCE, size);
    }

    private static ImageView crearImageView(String resourcePath, double size) {
        ImageView view = new ImageView();
        try (InputStream is = AppIconUtil.class.getResourceAsStream(resourcePath)) {
            if (is != null) {
                Image img = new Image(is, size * 2, size * 2, true, true);
                if (!img.isError()) {
                    view.setImage(img);
                }
            }
        } catch (Exception ignored) {
        }
        view.setFitWidth(size);
        view.setFitHeight(size);
        view.setPreserveRatio(true);
        view.setSmooth(true);
        return view;
    }
}

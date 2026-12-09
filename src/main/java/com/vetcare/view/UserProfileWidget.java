package com.vetcare.view;

import com.vetcare.util.IconFactory;
import javafx.geometry.Pos;
import javafx.scene.control.Label;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;

/**
 * Componente interactivo de perfil de usuario fijo en la parte inferior del
 * Sidebar. Muestra avatar circular con iniciales, indicador de sesión activa,
 * nombre y rol dinámicos, y un menú desplegable de acciones del usuario.
 */
public class UserProfileWidget extends VBox {

    private final Label lblIniciales = new Label();
    private final Label lblNombre = new Label();
    private final Label lblRol = new Label();
    private final StackPane chevronHolder = new StackPane();

    private final VBox dropdownMenu = new VBox(3);
    private final HBox itemMiPerfil;
    private final HBox itemEditarPerfil;
    private final HBox itemCambiarContrasena;
    private final HBox itemCerrarSesion;

    private boolean menuAbierto = false;

    public UserProfileWidget() {
        setSpacing(6);

        // --- Menú desplegable (se muestra arriba de la tarjeta para no cortarse en el borde inferior) ---
        itemMiPerfil = crearOpcionMenu("Mi perfil", IconFactory.STAFF, "#B5CECA", false);
        itemEditarPerfil = crearOpcionMenu("Editar perfil", IconFactory.EDIT, "#B5CECA", false);
        itemCambiarContrasena = crearOpcionMenu("Cambiar contraseña", IconFactory.LOCK, "#B5CECA", false);

        Region menuDivider = new Region();
        menuDivider.getStyleClass().add("sidebar-divider");

        itemCerrarSesion = crearOpcionMenu("Cerrar sesión", IconFactory.LOGOUT, "#FCA5A5", true);

        dropdownMenu.getStyleClass().add("profile-menu");
        dropdownMenu.getChildren().addAll(
                itemMiPerfil,
                itemEditarPerfil,
                itemCambiarContrasena,
                menuDivider,
                itemCerrarSesion
        );
        dropdownMenu.setVisible(false);
        dropdownMenu.setManaged(false);

        // --- Avatar circular con iniciales + indicador verde de sesión activa ---
        lblIniciales.getStyleClass().add("profile-avatar-initials");
        StackPane avatarCircle = new StackPane(lblIniciales);
        avatarCircle.getStyleClass().add("profile-avatar");

        Region statusDot = new Region();
        statusDot.getStyleClass().add("profile-status-dot");
        StackPane.setAlignment(statusDot, Pos.BOTTOM_RIGHT);

        StackPane avatarWrapper = new StackPane(avatarCircle, statusDot);
        avatarWrapper.setMinSize(38, 38);
        avatarWrapper.setMaxSize(38, 38);

        // --- Textos dinámicos (sin valores estáticos) ---
        lblNombre.getStyleClass().add("profile-name");
        lblNombre.setMaxWidth(138);
        lblRol.getStyleClass().add("profile-role");
        lblRol.setMaxWidth(138);

        VBox textBox = new VBox(2, lblNombre, lblRol);
        textBox.setAlignment(Pos.CENTER_LEFT);
        HBox.setHgrow(textBox, Priority.ALWAYS);

        // --- Flecha desplegable ---
        chevronHolder.getChildren().setAll(IconFactory.create(IconFactory.CHEVRON_UP, 16, "#B5CECA"));

        HBox profileCard = new HBox(10, avatarWrapper, textBox, chevronHolder);
        profileCard.getStyleClass().add("profile-card");
        profileCard.setOnMouseClicked(e -> toggleMenu());

        getChildren().addAll(dropdownMenu, profileCard);
    }

    private HBox crearOpcionMenu(String texto, String iconoSvg, String iconColor, boolean esLogout) {
        Label lbl = new Label(texto);
        lbl.getStyleClass().add(esLogout ? "profile-menu-logout-label" : "profile-menu-label");

        HBox row = new HBox(10, IconFactory.create(iconoSvg, 15, iconColor), lbl);
        row.getStyleClass().add(esLogout ? "profile-menu-logout" : "profile-menu-item");
        row.setAlignment(Pos.CENTER_LEFT);
        return row;
    }

    public void actualizarDatosUsuario(String nombreCompleto, String rol) {
        String nombreSeguro = nombreCompleto != null ? nombreCompleto.trim() : "";
        String rolSeguro = rol != null ? rol.trim() : "";

        lblNombre.setText(nombreSeguro);
        lblRol.setText(rolSeguro);
        lblIniciales.setText(calcularIniciales(nombreSeguro));
    }

    public static String calcularIniciales(String nombreCompleto) {
        if (nombreCompleto == null || nombreCompleto.isBlank()) {
            return "?";
        }
        String[] partes = nombreCompleto.trim().split("\\s+");
        if (partes.length == 1) {
            return partes[0].substring(0, Math.min(2, partes[0].length())).toUpperCase();
        }
        return (partes[0].substring(0, 1) + partes[partes.length - 1].substring(0, 1)).toUpperCase();
    }

    public void toggleMenu() {
        setMenuAbierto(!menuAbierto);
    }

    public void cerrarMenu() {
        setMenuAbierto(false);
    }

    private void setMenuAbierto(boolean abierto) {
        this.menuAbierto = abierto;
        dropdownMenu.setVisible(abierto);
        dropdownMenu.setManaged(abierto);
        chevronHolder.getChildren().setAll(IconFactory.create(
                abierto ? IconFactory.CHEVRON_DOWN : IconFactory.CHEVRON_UP,
                16, "#B5CECA"
        ));
    }

    public HBox getItemMiPerfil() {
        return itemMiPerfil;
    }

    public HBox getItemEditarPerfil() {
        return itemEditarPerfil;
    }

    public HBox getItemCambiarContrasena() {
        return itemCambiarContrasena;
    }

    public HBox getItemCerrarSesion() {
        return itemCerrarSesion;
    }
}

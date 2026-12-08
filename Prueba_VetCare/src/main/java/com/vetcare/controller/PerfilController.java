package com.vetcare.controller;

import com.vetcare.config.SessionManager;
import com.vetcare.dao.PersonalDAO;
import com.vetcare.model.Empleado;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.PasswordUtil;
import com.vetcare.view.UiComponents;
import com.vetcare.view.UserProfileWidget;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.PasswordField;
import javafx.scene.control.Separator;
import javafx.scene.control.TextField;
import javafx.scene.layout.GridPane;
import javafx.scene.layout.HBox;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;

/**
 * Controlador MVC para el componente de perfil del usuario en el Sidebar.
 * Reutiliza {@link PersonalDAO}, {@link SessionManager} y {@link PasswordUtil}.
 */
public class PerfilController {

    private final UserProfileWidget widget;
    private final PersonalDAO personalDAO = new PersonalDAO();
    private final Runnable onLogout;
    private final Runnable onProfileUpdated;

    public PerfilController(UserProfileWidget widget, Runnable onLogout, Runnable onProfileUpdated) {
        this.widget = widget;
        this.onLogout = onLogout;
        this.onProfileUpdated = onProfileUpdated;

        cargarDatosSesion();
        bindEvents();
    }

    private void bindEvents() {
        widget.getItemMiPerfil().setOnMouseClicked(e -> {
            widget.cerrarMenu();
            mostrarMiPerfil();
        });
        widget.getItemEditarPerfil().setOnMouseClicked(e -> {
            widget.cerrarMenu();
            editarPerfil();
        });
        widget.getItemCambiarContrasena().setOnMouseClicked(e -> {
            widget.cerrarMenu();
            cambiarContrasena();
        });
        widget.getItemCerrarSesion().setOnMouseClicked(e -> {
            widget.cerrarMenu();
            cerrarSesion();
        });
    }

    /**
     * Sincroniza la información del usuario activo desde la base de datos y la
     * sesión.
     */
    public void cargarDatosSesion() {
        UsuarioSesion sesion = SessionManager.getUsuarioActual();
        if (sesion == null) {
            return;
        }
        try {
            Empleado emp = personalDAO.obtenerEmpleadoPorId(sesion.getNumIdentidadEmpleado());
            if (emp != null) {
                sesion.setNombreCompleto(emp.getNombreCompleto().trim());
                sesion.setCorreo(emp.getCorreo());
            }
        } catch (Exception ignored) {
            // Si hay fallo temporal de lectura, mantiene los datos actuales de SessionManager
        }
        widget.actualizarDatosUsuario(sesion.getNombreCompleto(), sesion.getNombreRol());
    }

    private void mostrarMiPerfil() {
        UsuarioSesion sesion = SessionManager.getUsuarioActual();
        if (sesion == null) {
            return;
        }

        Empleado emp = null;
        try {
            emp = personalDAO.obtenerEmpleadoPorId(sesion.getNumIdentidadEmpleado());
        } catch (Exception ex) {
            AlertUtil.sqlError("consultar los datos del perfil", ex);
        }

        Dialog<Void> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle("Mi Perfil");
        dialog.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

        Label lblInit = new Label(UserProfileWidget.calcularIniciales(sesion.getNombreCompleto()));
        lblInit.setStyle("-fx-text-fill: #FFFFFF; -fx-font-size: 20px; -fx-font-weight: bold;");
        StackPane avatar = new StackPane(lblInit);
        avatar.setStyle("-fx-background-color: #0D9488; -fx-background-radius: 50; -fx-min-width: 56; -fx-min-height: 56; -fx-max-width: 56; -fx-max-height: 56;");

        Label lblNom = new Label(sesion.getNombreCompleto());
        lblNom.setStyle("-fx-font-size: 17px; -fx-font-weight: bold; -fx-text-fill: #0F172A;");

        Label lblRolBadge = new Label(sesion.getNombreRol());
        lblRolBadge.getStyleClass().add("pill-active");

        Label lblOnline = new Label("● Sesión activa");
        lblOnline.setStyle("-fx-text-fill: #15803D; -fx-font-size: 11.5px; -fx-font-weight: 600;");

        HBox header = new HBox(14, avatar, new VBox(4, lblNom, new HBox(8, lblRolBadge, lblOnline)));
        header.setAlignment(Pos.CENTER_LEFT);

        GridPane grid = new GridPane();
        grid.setHgap(18);
        grid.setVgap(10);
        grid.setPadding(new Insets(8, 0, 4, 0));

        agregarFilaDetalle(grid, 0, "Usuario:", sesion.getNombreUsuario());
        agregarFilaDetalle(grid, 1, "Identidad:", sesion.getNumIdentidadEmpleado());
        agregarFilaDetalle(grid, 2, "Rol del sistema:", sesion.getNombreRol());
        agregarFilaDetalle(grid, 3, "Puesto:", emp != null && emp.getNombreTipoEmpleado() != null ? emp.getNombreTipoEmpleado() : "-");
        agregarFilaDetalle(grid, 4, "Teléfono:", emp != null && emp.getTelefono() != null ? emp.getTelefono() : "-");
        agregarFilaDetalle(grid, 5, "Correo:", emp != null && emp.getCorreo() != null ? emp.getCorreo() : sesion.getCorreo());

        VBox content = new VBox(14, header, new Separator(), grid);
        content.setPadding(new Insets(16));
        content.setPrefWidth(420);
        dialog.getDialogPane().setContent(content);
        dialog.showAndWait();
    }

    private void agregarFilaDetalle(GridPane grid, int row, String titulo, String valor) {
        Label k = new Label(titulo);
        k.setStyle("-fx-font-weight: bold; -fx-text-fill: #475569;");
        Label v = new Label(valor != null ? valor : "-");
        v.setStyle("-fx-text-fill: #0F172A;");
        grid.add(k, 0, row);
        grid.add(v, 1, row);
    }

    private void editarPerfil() {
        UsuarioSesion sesion = SessionManager.getUsuarioActual();
        if (sesion == null) {
            return;
        }

        Empleado actual;
        try {
            actual = personalDAO.obtenerEmpleadoPorId(sesion.getNumIdentidadEmpleado());
            if (actual == null) {
                AlertUtil.warning("Perfil no encontrado", "No se encontraron los datos del empleado asociado a tu usuario.");
                return;
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar tus datos personales", ex);
            return;
        }

        Dialog<Empleado> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle("Editar Mi Perfil");
        dialog.setHeaderText("Actualiza tus datos personales (tu rol y permisos no pueden modificarse aquí).");
        ButtonType btnGuardar = new ButtonType("Guardar cambios", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        // Campos de solo lectura (el usuario no puede cambiar su rol ni identidad)
        TextField txtDni = new TextField(actual.getNumIdentidad());
        txtDni.setDisable(true);
        TextField txtRol = new TextField(sesion.getNombreRol());
        txtRol.setDisable(true);

        // Campos personales editables
        TextField txtNombre = new TextField(actual.getNombre());
        TextField txtApellido = new TextField(actual.getApellido());
        TextField txtTelefono = new TextField(actual.getTelefono());
        TextField txtCorreo = new TextField(actual.getCorreo());

        VBox content = new VBox(10,
                new HBox(10, UiComponents.labeledField("Identidad", txtDni), UiComponents.labeledField("Rol (solo lectura)", txtRol)),
                new HBox(10, UiComponents.labeledField("Nombres *", txtNombre), UiComponents.labeledField("Apellidos *", txtApellido)),
                new HBox(10, UiComponents.labeledField("Teléfono *", txtTelefono), UiComponents.labeledField("Correo electrónico *", txtCorreo))
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(460);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                if (txtNombre.getText().isBlank() || txtApellido.getText().isBlank()
                        || txtTelefono.getText().isBlank() || txtCorreo.getText().isBlank()) {
                    AlertUtil.warning("Campos requeridos", "Todos los campos personales marcados con * son obligatorios.");
                    return null;
                }
                Empleado actualizado = new Empleado();
                actualizado.setNumIdentidad(actual.getNumIdentidad());
                actualizado.setNombre(txtNombre.getText().trim());
                actualizado.setApellido(txtApellido.getText().trim());
                actualizado.setTelefono(txtTelefono.getText().trim());
                actualizado.setCorreo(txtCorreo.getText().trim());
                // Conservar el puesto/tipo original sin permitir escalación de privilegios
                actualizado.setIdTipoEmpleado(actual.getIdTipoEmpleado());
                return actualizado;
            }
            return null;
        });

        dialog.showAndWait().ifPresent(emp -> {
            try {
                personalDAO.actualizarEmpleado(emp);
                sesion.setNombreCompleto(emp.getNombreCompleto().trim());
                sesion.setCorreo(emp.getCorreo());
                widget.actualizarDatosUsuario(sesion.getNombreCompleto(), sesion.getNombreRol());
                if (onProfileUpdated != null) {
                    onProfileUpdated.run();
                }
                AlertUtil.info("Perfil actualizado", "Tus datos personales se actualizaron correctamente.");
            } catch (Exception ex) {
                AlertUtil.sqlError("actualizar tu perfil", ex);
            }
        });
    }

    private void cambiarContrasena() {
        UsuarioSesion sesion = SessionManager.getUsuarioActual();
        if (sesion == null) {
            return;
        }

        Dialog<String[]> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle("Cambiar Contraseña");
        dialog.setHeaderText("Por seguridad, confirma tu contraseña actual antes de definir una nueva.");
        ButtonType btnGuardar = new ButtonType("Actualizar contraseña", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        PasswordField txtActual = new PasswordField();
        txtActual.setPromptText("Contraseña actual");
        PasswordField txtNueva = new PasswordField();
        txtNueva.setPromptText("Mínimo 6 caracteres");
        PasswordField txtConfirmar = new PasswordField();
        txtConfirmar.setPromptText("Repite la nueva contraseña");

        VBox content = new VBox(10,
                UiComponents.labeledField("Contraseña actual *", txtActual),
                UiComponents.labeledField("Nueva contraseña *", txtNueva),
                UiComponents.labeledField("Confirmar nueva contraseña *", txtConfirmar)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(390);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                return new String[]{txtActual.getText(), txtNueva.getText(), txtConfirmar.getText()};
            }
            return null;
        });

        dialog.showAndWait().ifPresent(vals -> {
            String actual = vals[0];
            String nueva = vals[1];
            String confirmar = vals[2];

            if (actual.isEmpty() || nueva.isEmpty() || confirmar.isEmpty()) {
                AlertUtil.warning("Campos vacíos", "Completa todos los campos de contraseña.");
                return;
            }
            if (!PasswordUtil.verify(actual, sesion.getContrasenaHash())) {
                AlertUtil.error("Contraseña incorrecta", "La contraseña actual ingresada no es válida.");
                return;
            }
            if (nueva.length() < 6) {
                AlertUtil.warning("Contraseña débil", "La nueva contraseña debe tener al menos 6 caracteres.");
                return;
            }
            if (!nueva.equals(confirmar)) {
                AlertUtil.warning("No coincide", "La nueva contraseña y su confirmación no coinciden.");
                return;
            }
            if (PasswordUtil.verify(nueva, sesion.getContrasenaHash())) {
                AlertUtil.warning("Sin cambios", "La nueva contraseña debe ser diferente a la actual.");
                return;
            }

            try {
                String nuevoHash = personalDAO.cambiarContrasenaUsuario(sesion.getIdUsuario(), nueva);
                sesion.setContrasenaHash(nuevoHash);
                AlertUtil.info("Contraseña actualizada", "Tu contraseña ha sido cambiada de forma segura.");
            } catch (Exception ex) {
                AlertUtil.sqlError("cambiar la contraseña", ex);
            }
        });
    }

    private void cerrarSesion() {
        if (AlertUtil.confirm("Cerrar Sesión", "¿Deseas cerrar la sesión actual?")) {
            SessionManager.cerrarSesion();
            onLogout.run();
        }
    }
}

package com.vetcare.controller;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.config.SessionManager;
import com.vetcare.dao.AuthDAO;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.LoginView;
import com.vetcare.view.UiComponents;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.CheckBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.PasswordField;
import javafx.scene.control.TextField;
import javafx.scene.layout.VBox;

import java.util.Optional;

public class LoginController {

    private final LoginView view;
    private final AuthDAO authDAO = new AuthDAO();
    private final Runnable onLoginSuccess;

    public LoginController(LoginView view, Runnable onLoginSuccess) {
        this.view = view;
        this.onLoginSuccess = onLoginSuccess;
        initEvents();
    }

    private void initEvents() {
        view.getBtnIngresar().setOnAction(e -> intentarLogin());
        view.getLnkConfigDb().setOnAction(e -> abrirDialogoConexion());
    }

    private void intentarLogin() {
        String user = view.getTxtUsuario().getText().trim();
        String pass = view.getTxtPassword().getText();

        if (user.isEmpty() || pass.isEmpty()) {
            view.getLblMensaje().setText("Ingresa tu usuario y contraseña.");
            return;
        }

        view.getLblMensaje().setText("");
        try {
            Optional<UsuarioSesion> sesionOpt = authDAO.autenticar(user, pass);
            if (sesionOpt.isPresent()) {
                SessionManager.iniciarSesion(sesionOpt.get());
                onLoginSuccess.run();
            } else {
                view.getLblMensaje().setText("Usuario o contraseña incorrectos.");
            }
        } catch (Exception ex) {
            view.getLblMensaje().setText("No se pudo conectar a MySQL: " + AlertUtil.extraerMensajeAmigable(ex));
        }
    }

    private void abrirDialogoConexion() {
        Dialog<Boolean> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle("Configurar Conexión MySQL");
        dialog.setHeaderText("Parámetros locales del servidor MySQL (esquema vetcare)");

        ButtonType btnProbarGuardar = new ButtonType("Probar y Aplicar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnProbarGuardar, ButtonType.CANCEL);

        TextField txtHost = new TextField(DatabaseConnection.getHost());
        TextField txtPort = new TextField(DatabaseConnection.getPort());
        TextField txtDb = new TextField(DatabaseConnection.getDbName());
        TextField txtUser = new TextField(DatabaseConnection.getUser());
        PasswordField txtPass = new PasswordField();
        txtPass.setText(DatabaseConnection.getPassword());
        txtPass.setPromptText("Dejar vacío si MySQL no usa contraseña");
        CheckBox chkGuardarLocal = new CheckBox("Guardar en este equipo (db.properties local)");
        chkGuardarLocal.setSelected(true);

        VBox content = new VBox(10,
                UiComponents.labeledField("Host", txtHost),
                UiComponents.labeledField("Puerto", txtPort),
                UiComponents.labeledField("Base de datos", txtDb),
                UiComponents.labeledField("Usuario MySQL", txtUser),
                UiComponents.labeledField("Contraseña MySQL", txtPass),
                chkGuardarLocal
        );
        content.setPadding(new Insets(12));
        content.setPrefWidth(360);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnProbarGuardar) {
                DatabaseConnection.updateCredentials(
                        txtHost.getText(), txtPort.getText(), txtDb.getText(),
                        txtUser.getText(), txtPass.getText()
                );
                boolean ok = DatabaseConnection.testConnection();
                if (ok && chkGuardarLocal.isSelected()) {
                    try {
                        DatabaseConnection.saveLocalConfig();
                    } catch (Exception ex) {
                        AlertUtil.warning("Aviso", "Conectado, pero no se pudo guardar db.properties local: " + ex.getMessage());
                    }
                }
                return ok;
            }
            return null;
        });

        Optional<Boolean> result = dialog.showAndWait();
        result.ifPresent(ok -> {
            if (ok) {
                AlertUtil.info("Conexión exitosa", "Conectado correctamente a " + DatabaseConnection.getConnectionSummary());
                view.getLblMensaje().setText("");
            } else {
                AlertUtil.error("Error de conexión", "No fue posible conectar con MySQL usando esos datos.");
            }
        });
    }
}

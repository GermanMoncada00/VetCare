package com.vetcare.controller;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.config.SessionManager;
import com.vetcare.dao.AuthDAO;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.LoginView;
import com.vetcare.view.UiComponents;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Dialog;
import javafx.scene.control.PasswordField;
import javafx.scene.control.TextField;
import javafx.scene.layout.VBox;

import java.sql.SQLException;
import java.util.Optional;

public class LoginController {

    private final LoginView view;
    private final AuthDAO authDAO = new AuthDAO();
    private final Runnable onLoginSuccess;

    public LoginController(LoginView view, Runnable onLoginSuccess) {
        this.view = view;
        this.onLoginSuccess = onLoginSuccess;
        actualizarResumenServidor();
        if (!DatabaseConnection.getPassword().isEmpty()) {
            view.getTxtDbPassword().setText(DatabaseConnection.getPassword());
        }
        initEvents();
    }

    private void initEvents() {
        view.getBtnIngresar().setOnAction(e -> intentarLogin());
        view.getLnkConfigDb().setOnAction(e -> abrirDialogoConexion());
    }

    private void actualizarResumenServidor() {
        view.getLblServidorInfo().setText("MySQL: " + DatabaseConnection.getConnectionSummary());
    }

    private void intentarLogin() {
        String user = view.getTxtUsuario().getText().trim();
        String pass = view.getTxtPassword().getText();
        String dbPass = view.getTxtDbPassword().getText();

        if (user.isEmpty() || pass.isEmpty()) {
            view.getLblMensaje().setText("Ingresa tu usuario y contraseña de VetCare.");
            return;
        }

        // Aplicar la contraseña del servidor MySQL ingresada en el formulario
        DatabaseConnection.setPassword(dbPass);
        view.getLblMensaje().setText("");

        try {
            Optional<UsuarioSesion> sesionOpt = authDAO.autenticar(user, pass);
            if (sesionOpt.isPresent()) {
                SessionManager.iniciarSesion(sesionOpt.get());
                onLoginSuccess.run();
            } else {
                view.getLblMensaje().setText("Credenciales de VetCare incorrectas o usuario inactivo.");
            }
        } catch (SQLException sqlEx) {
            if (sqlEx.getErrorCode() == 1045) {
                view.getLblMensaje().setText(
                        "Contraseña del servidor MySQL incorrecta para el usuario '" + DatabaseConnection.getUser() + "'."
                );
                view.getTxtDbPassword().requestFocus();
                view.getTxtDbPassword().selectAll();
            } else {
                view.getLblMensaje().setText("No se pudo conectar a MySQL: " + AlertUtil.extraerMensajeAmigable(sqlEx));
            }
        } catch (Exception ex) {
            view.getLblMensaje().setText("Error al iniciar sesión: " + AlertUtil.extraerMensajeAmigable(ex));
        }
    }

    private void abrirDialogoConexion() {
        Dialog<Boolean> dialog = new Dialog<>();
        dialog.setTitle("Configurar Servidor MySQL");
        dialog.setHeaderText("Parámetros de conexión al servidor MySQL (esquema vetcare)");

        ButtonType btnProbarGuardar = new ButtonType("Probar y Aplicar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnProbarGuardar, ButtonType.CANCEL);

        TextField txtHost = new TextField(DatabaseConnection.getHost());
        TextField txtPort = new TextField(DatabaseConnection.getPort());
        TextField txtDb = new TextField(DatabaseConnection.getDbName());
        TextField txtUser = new TextField(DatabaseConnection.getUser());
        PasswordField txtPass = new PasswordField();
        txtPass.setText(view.getTxtDbPassword().getText());
        txtPass.setPromptText("Contraseña del servidor MySQL");

        VBox content = new VBox(10,
                UiComponents.labeledField("Host", txtHost),
                UiComponents.labeledField("Puerto", txtPort),
                UiComponents.labeledField("Base de datos", txtDb),
                UiComponents.labeledField("Usuario MySQL", txtUser),
                UiComponents.labeledField("Contraseña MySQL", txtPass)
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
                view.getTxtDbPassword().setText(txtPass.getText());
                actualizarResumenServidor();
                return DatabaseConnection.testConnection();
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

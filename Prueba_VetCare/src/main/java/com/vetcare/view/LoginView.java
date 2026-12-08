package com.vetcare.view;

import com.vetcare.util.IconFactory;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.Hyperlink;
import javafx.scene.control.Label;
import javafx.scene.control.PasswordField;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;

/**
 * Vista de inicio de sesión con fondo ilustrado Vet-Care y tarjeta Material
 * Design flotando a la derecha (solo Usuario y Contraseña).
 */
public class LoginView extends StackPane {

    private final TextField txtUsuario = new TextField();
    private final PasswordField txtPassword = new PasswordField();
    private final Button btnIngresar;
    private final Hyperlink lnkConfigDb = new Hyperlink("Configurar conexión MySQL");
    private final Label lblMensaje = new Label();

    public LoginView() {
        getStyleClass().add("login-root");

        // Tarjeta Material Design a la derecha (dejando visible el logo Vet-Care a la izquierda)
        Label lblWelcome = new Label("Iniciar Sesión");
        lblWelcome.setStyle("-fx-font-size: 24px; -fx-font-weight: bold; -fx-text-fill: #0F172A;");

        Label lblHint = new Label("Ingresa tu usuario y contraseña para continuar.");
        lblHint.getStyleClass().add("page-subtitle");
        lblHint.setWrapText(true);

        txtUsuario.setPromptText("Ej. admin");
        txtUsuario.setPrefHeight(40);

        txtPassword.setPromptText("••••••••");
        txtPassword.setPrefHeight(40);

        btnIngresar = UiComponents.iconButton("Ingresar al Sistema", IconFactory.LOCK, "#FFFFFF", "btn-primary");
        btnIngresar.setMaxWidth(Double.MAX_VALUE);
        btnIngresar.setPrefHeight(42);
        btnIngresar.setDefaultButton(true);

        lblMensaje.setStyle("-fx-text-fill: #DC2626; -fx-font-size: 12px; -fx-font-weight: 600;");
        lblMensaje.setWrapText(true);
        lblMensaje.setMinHeight(18);

        lnkConfigDb.setStyle("-fx-text-fill: #64748B; -fx-font-size: 11.5px; -fx-padding: 0;");

        VBox formCard = new VBox(14,
                lblWelcome,
                lblHint,
                UiComponents.labeledField("Usuario", txtUsuario),
                UiComponents.labeledField("Contraseña", txtPassword),
                lblMensaje,
                btnIngresar,
                lnkConfigDb
        );
        formCard.getStyleClass().add("login-card");
        formCard.setStyle("-fx-background-color: rgba(255, 255, 255, 0.96); -fx-background-radius: 18;");
        formCard.setPadding(new Insets(36, 34, 32, 34));
        formCard.setAlignment(Pos.CENTER_LEFT);
        formCard.setPrefWidth(375);
        formCard.setMaxWidth(385);
        formCard.setMaxHeight(430);

        Region leftSpacer = new Region();
        HBox.setHgrow(leftSpacer, Priority.ALWAYS);

        HBox layout = new HBox(leftSpacer, formCard);
        layout.setAlignment(Pos.CENTER_RIGHT);
        layout.setPadding(new Insets(32, 56, 32, 32));

        getChildren().add(layout);
    }

    public TextField getTxtUsuario() {
        return txtUsuario;
    }

    public PasswordField getTxtPassword() {
        return txtPassword;
    }

    public Button getBtnIngresar() {
        return btnIngresar;
    }

    public Hyperlink getLnkConfigDb() {
        return lnkConfigDb;
    }

    public Label getLblMensaje() {
        return lblMensaje;
    }
}

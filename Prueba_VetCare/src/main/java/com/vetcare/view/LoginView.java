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
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;

/**
 * Vista de inicio de sesión con estética Material Design.
 * Solicita únicamente usuario y contraseña de VetCare.
 */
public class LoginView extends StackPane {

    private final TextField txtUsuario = new TextField();
    private final PasswordField txtPassword = new PasswordField();
    private final Button btnIngresar;
    private final Hyperlink lnkConfigDb = new Hyperlink("Configurar conexión MySQL");
    private final Label lblMensaje = new Label();

    public LoginView() {
        getStyleClass().add("login-root");
        setPadding(new Insets(32));

        // Panel izquierdo (Branding VetCare)
        StackPane logoCircle = new StackPane(IconFactory.create(IconFactory.PETS, 38, "#FFFFFF"));
        logoCircle.setStyle("-fx-background-color: rgba(255,255,255,0.18); -fx-background-radius: 50; -fx-min-width: 72; -fx-min-height: 72; -fx-max-width: 72; -fx-max-height: 72;");

        Label lblBrand = new Label("VetCare");
        lblBrand.setStyle("-fx-text-fill: #FFFFFF; -fx-font-size: 30px; -fx-font-weight: bold;");

        Label lblTagline = new Label("Sistema Integral de Gestión Veterinaria");
        lblTagline.setStyle("-fx-text-fill: #E0F2FE; -fx-font-size: 13px;");
        lblTagline.setWrapText(true);

        Label lblFeatures = new Label(
                "• Gestión clínica, pacientes y citas\n" +
                "• Inventario, servicios y facturación\n" +
                "• Seguridad con procedimientos almacenados\n" +
                "• Dashboard KPIs con gráficos en tiempo real"
        );
        lblFeatures.setStyle("-fx-text-fill: #CCFBF1; -fx-font-size: 12.5px; -fx-line-spacing: 5;");

        VBox brandPanel = new VBox(16, logoCircle, lblBrand, lblTagline, lblFeatures);
        brandPanel.getStyleClass().add("login-brand-panel");
        brandPanel.setAlignment(Pos.CENTER_LEFT);
        brandPanel.setPrefWidth(330);

        // Panel derecho (Formulario: únicamente Usuario y Contraseña)
        Label lblWelcome = new Label("Iniciar Sesión");
        lblWelcome.setStyle("-fx-font-size: 24px; -fx-font-weight: bold; -fx-text-fill: #0F172A;");

        Label lblHint = new Label("Ingresa tu usuario y contraseña para continuar.");
        lblHint.getStyleClass().add("page-subtitle");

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
        lblMensaje.setMinHeight(20);

        lnkConfigDb.setStyle("-fx-text-fill: #64748B; -fx-font-size: 11.5px; -fx-padding: 0;");

        VBox formPanel = new VBox(14,
                lblWelcome,
                lblHint,
                UiComponents.labeledField("Usuario", txtUsuario),
                UiComponents.labeledField("Contraseña", txtPassword),
                lblMensaje,
                btnIngresar,
                lnkConfigDb
        );
        formPanel.setPadding(new Insets(38, 36, 36, 36));
        formPanel.setAlignment(Pos.CENTER_LEFT);
        formPanel.setPrefWidth(380);
        HBox.setHgrow(formPanel, Priority.ALWAYS);

        HBox card = new HBox(brandPanel, formPanel);
        card.getStyleClass().add("login-card");
        card.setMaxWidth(720);
        card.setMaxHeight(450);

        getChildren().add(card);
    }

    public TextField getTxtUsuario() { return txtUsuario; }
    public PasswordField getTxtPassword() { return txtPassword; }
    public Button getBtnIngresar() { return btnIngresar; }
    public Hyperlink getLnkConfigDb() { return lnkConfigDb; }
    public Label getLblMensaje() { return lblMensaje; }
}

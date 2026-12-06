package com.vetcare;

import com.vetcare.controller.LoginController;
import com.vetcare.controller.MainLayoutController;
import com.vetcare.view.LoginView;
import com.vetcare.view.MainLayoutView;
import javafx.application.Application;
import javafx.scene.Parent;
import javafx.scene.Scene;
import javafx.stage.Stage;

import java.util.Objects;

/**
 * Aplicación principal JavaFX 25 - VetCare (Patrón MVC + Material Design).
 */
public class VetCareApplication extends Application {

    private static final String CSS_PATH = "/styles/material-vetcare.css";
    private Stage primaryStage;

    @Override
    public void start(Stage stage) {
        this.primaryStage = stage;
        primaryStage.setTitle("VetCare - Sistema de Gestión Veterinaria");
        primaryStage.setMinWidth(1024);
        primaryStage.setMinHeight(600);

        mostrarLogin();
        primaryStage.show();
    }

    private void mostrarLogin() {
        LoginView loginView = new LoginView();
        new LoginController(loginView, this::mostrarPrincipal);
        aplicarEscena(loginView, 1080, 620);
        primaryStage.centerOnScreen();
    }

    private void mostrarPrincipal() {
        MainLayoutView mainView = new MainLayoutView();
        new MainLayoutController(mainView, this::mostrarLogin);
        aplicarEscena(mainView, 1320, 820);
        primaryStage.centerOnScreen();
    }

    private void aplicarEscena(Parent root, double width, double height) {
        Scene scene = new Scene(root, width, height);
        scene.getStylesheets().add(Objects.requireNonNull(getClass().getResource(CSS_PATH)).toExternalForm());
        primaryStage.setScene(scene);
    }

    public static void main(String[] args) {
        launch(args);
    }
}

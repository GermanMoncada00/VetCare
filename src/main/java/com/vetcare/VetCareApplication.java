package com.vetcare;

import com.vetcare.controller.LoginController;
import com.vetcare.controller.MainLayoutController;
import com.vetcare.util.AppIconUtil;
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
        AppIconUtil.setPrimaryStage(primaryStage);
        primaryStage.setTitle("VetCare - Sistema de Gestión Veterinaria");
        primaryStage.setMinWidth(1024);
        primaryStage.setMinHeight(600);

        mostrarLogin();
        primaryStage.setMaximized(true);
        primaryStage.show();
    }

    private void mostrarLogin() {
        LoginView loginView = new LoginView();
        new LoginController(loginView, this::mostrarPrincipal);
        aplicarEscena(loginView, 1080, 620);
        primaryStage.setMaximized(true);
    }

    private void mostrarPrincipal() {
        MainLayoutView mainView = new MainLayoutView();
        new MainLayoutController(mainView, this::mostrarLogin);
        aplicarEscena(mainView, 1320, 820);
        primaryStage.setMaximized(true);
    }

    private void aplicarEscena(Parent root, double width, double height) {
        Scene scene = primaryStage.getScene();
        if (scene == null) {
            scene = new Scene(root, width, height);
            scene.getStylesheets().add(Objects.requireNonNull(getClass().getResource(CSS_PATH)).toExternalForm());
            primaryStage.setScene(scene);
        } else {
            scene.setRoot(root);
        }
    }

    public static void main(String[] args) {
        launch(args);
    }
}

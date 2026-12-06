package com.vetcare.view;

import com.vetcare.util.IconFactory;
import com.vetcare.util.ProductImageManager;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.Node;
import javafx.scene.control.Button;
import javafx.scene.control.Label;
import javafx.scene.control.TableCell;
import javafx.scene.control.TableColumn;
import javafx.scene.image.ImageView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;
import javafx.scene.shape.Rectangle;
import javafx.util.Callback;

/**
 * Componentes reutilizables estilo Material Design para las vistas de VetCare.
 */
public final class UiComponents {

    private UiComponents() {
    }

    public static Button iconButton(String text, String svgIcon, String iconColor, String styleClass) {
        Button btn = new Button(text);
        btn.getStyleClass().add(styleClass);
        if (svgIcon != null) {
            btn.setGraphic(IconFactory.create(svgIcon, 15, iconColor));
            btn.setGraphicTextGap(7);
        }
        return btn;
    }

    public static HBox pageHeader(String title, String subtitle, Node... rightControls) {
        Label lblTitle = new Label(title);
        lblTitle.getStyleClass().add("page-title");

        Label lblSub = new Label(subtitle);
        lblSub.getStyleClass().add("page-subtitle");

        VBox textBox = new VBox(2, lblTitle, lblSub);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox header = new HBox(12, textBox, spacer);
        header.setAlignment(Pos.CENTER_LEFT);
        if (rightControls != null && rightControls.length > 0) {
            HBox actions = new HBox(8, rightControls);
            actions.setAlignment(Pos.CENTER_RIGHT);
            header.getChildren().add(actions);
        }
        return header;
    }

    public static VBox labeledField(String labelText, Node control) {
        Label lbl = new Label(labelText);
        lbl.getStyleClass().add("form-label");
        VBox box = new VBox(4, lbl, control);
        HBox.setHgrow(box, Priority.ALWAYS);
        return box;
    }

    public static <T> Callback<TableColumn<T, String>, TableCell<T, String>> thumbnailCellFactory(String directorioDefault) {
        return col -> new TableCell<>() {
            private final ImageView imageView = new ImageView();
            private final StackPane frame = new StackPane(imageView);

            {
                imageView.setFitWidth(40);
                imageView.setFitHeight(40);
                imageView.setPreserveRatio(true);
                imageView.setSmooth(true);
                Rectangle clip = new Rectangle(40, 40);
                clip.setArcWidth(8);
                clip.setArcHeight(8);
                imageView.setClip(clip);
                frame.getStyleClass().add("product-thumb-frame");
                setAlignment(Pos.CENTER);
            }

            @Override
            protected void updateItem(String rutaImagen, boolean empty) {
                super.updateItem(rutaImagen, empty);
                if (empty) {
                    setGraphic(null);
                } else {
                    imageView.setImage(ProductImageManager.cargarImagen(rutaImagen, directorioDefault, 80, 80));
                    setGraphic(frame);
                }
            }
        };
    }

    public static <T> Callback<TableColumn<T, Boolean>, TableCell<T, Boolean>> statusBadgeCellFactory() {
        return col -> new TableCell<>() {
            @Override
            protected void updateItem(Boolean activo, boolean empty) {
                super.updateItem(activo, empty);
                if (empty || activo == null) {
                    setGraphic(null);
                    setText(null);
                } else {
                    Label pill = new Label(activo ? "Activo" : "Inactivo");
                    pill.getStyleClass().add(activo ? "pill-active" : "pill-inactive");
                    setGraphic(pill);
                    setText(null);
                }
            }
        };
    }

    public static VBox kpiCard(String title, Label valueLabel, Label subLabel,
                               String svgIcon, String iconColor, String badgeStyleClass) {
        Label lblTitle = new Label(title);
        lblTitle.getStyleClass().add("kpi-title");

        StackPane badge = new StackPane(IconFactory.create(svgIcon, 18, iconColor));
        badge.getStyleClass().add(badgeStyleClass);

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox topRow = new HBox(8, lblTitle, spacer, badge);
        topRow.setAlignment(Pos.CENTER_LEFT);

        valueLabel.getStyleClass().add("kpi-value");

        VBox card = new VBox(8, topRow, valueLabel, subLabel);
        card.getStyleClass().add("kpi-card");
        card.setPadding(new Insets(16, 18, 16, 18));
        HBox.setHgrow(card, Priority.ALWAYS);
        card.setMaxWidth(Double.MAX_VALUE);
        return card;
    }
}

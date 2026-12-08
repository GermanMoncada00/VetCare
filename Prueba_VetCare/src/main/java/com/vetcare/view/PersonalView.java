package com.vetcare.view;

import com.vetcare.model.Empleado;
import com.vetcare.model.Usuario;
import com.vetcare.model.Veterinario;
import com.vetcare.util.IconFactory;
import javafx.beans.property.SimpleBooleanProperty;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleLongProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.CheckBox;
import javafx.scene.control.Tab;
import javafx.scene.control.TabPane;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

public class PersonalView extends VBox {

    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnRefrescar;

    // Empleados
    private final TableView<Empleado> tblEmpleados = new TableView<>();
    private final Button btnNuevoEmp;
    private final Button btnEditarEmp;
    private final Button btnElimEmp;
    private final Button btnRestEmp;

    // Veterinarios
    private final TableView<Veterinario> tblVeterinarios = new TableView<>();
    private final Button btnNuevoVet;
    private final Button btnEditarVet;
    private final Button btnElimVet;
    private final Button btnRestVet;

    // Usuarios
    private final TableView<Usuario> tblUsuarios = new TableView<>();
    private final Button btnNuevoUsr;
    private final Button btnEditarUsr;
    private final Button btnElimUsr;
    private final Button btnRestUsr;

    public PersonalView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");
        HBox header = UiComponents.pageHeader("Personal, Veterinarios y Usuarios",
                "Administración de colaboradores, médicos veterinarios y cuentas de acceso", chkInactivos, btnRefrescar);

        // --- TAB Empleados ---
        btnNuevoEmp = UiComponents.iconButton("Nuevo Empleado", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditarEmp = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnElimEmp = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestEmp = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");

        tblEmpleados.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        TableColumn<Empleado, String> cEmpDni = new TableColumn<>("Identidad");
        cEmpDni.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNumIdentidad()));
        TableColumn<Empleado, String> cEmpNom = new TableColumn<>("Nombre Completo");
        cEmpNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCompleto()));
        TableColumn<Empleado, String> cEmpTel = new TableColumn<>("Teléfono");
        cEmpTel.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTelefono()));
        TableColumn<Empleado, String> cEmpCor = new TableColumn<>("Correo");
        cEmpCor.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCorreo()));
        TableColumn<Empleado, String> cEmpTipo = new TableColumn<>("Puesto");
        cEmpTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreTipoEmpleado()));
        TableColumn<Empleado, Boolean> cEmpEst = new TableColumn<>("Estado");
        cEmpEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isEstado()));
        cEmpEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        cEmpEst.setMaxWidth(100);
        tblEmpleados.getColumns().addAll(cEmpDni, cEmpNom, cEmpTel, cEmpCor, cEmpTipo, cEmpEst);

        VBox boxEmp = tabCard(tblEmpleados, btnNuevoEmp, btnEditarEmp, btnElimEmp, btnRestEmp);

        // --- TAB Veterinarios ---
        btnNuevoVet = UiComponents.iconButton("Asignar Veterinario", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditarVet = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnElimVet = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestVet = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");

        tblVeterinarios.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        TableColumn<Veterinario, Number> cVetId = new TableColumn<>("ID");
        cVetId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdVeterinario()));
        cVetId.setMaxWidth(60);
        TableColumn<Veterinario, String> cVetNom = new TableColumn<>("Veterinario");
        cVetNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreVeterinario()));
        TableColumn<Veterinario, String> cVetCol = new TableColumn<>("Cód. Colegiado");
        cVetCol.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCodigoColegiado() != null ? d.getValue().getCodigoColegiado().toString() : "-"));
        TableColumn<Veterinario, String> cVetEsp = new TableColumn<>("Especialidad");
        cVetEsp.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreEspecialidad()));
        TableColumn<Veterinario, Boolean> cVetEst = new TableColumn<>("Estado");
        cVetEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isEstado()));
        cVetEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        cVetEst.setMaxWidth(100);
        tblVeterinarios.getColumns().addAll(cVetId, cVetNom, cVetCol, cVetEsp, cVetEst);

        VBox boxVet = tabCard(tblVeterinarios, btnNuevoVet, btnEditarVet, btnElimVet, btnRestVet);

        // --- TAB Usuarios ---
        btnNuevoUsr = UiComponents.iconButton("Nuevo Usuario", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditarUsr = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnElimUsr = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestUsr = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");

        tblUsuarios.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        TableColumn<Usuario, Number> cUsrId = new TableColumn<>("ID");
        cUsrId.setCellValueFactory(d -> new SimpleLongProperty(d.getValue().getIdUsuario()));
        cUsrId.setMaxWidth(60);
        TableColumn<Usuario, String> cUsrNom = new TableColumn<>("Usuario");
        cUsrNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreUsuario()));
        TableColumn<Usuario, String> cUsrEmp = new TableColumn<>("Empleado");
        cUsrEmp.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreEmpleado()));
        TableColumn<Usuario, String> cUsrRol = new TableColumn<>("Rol");
        cUsrRol.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreRol()));
        TableColumn<Usuario, Boolean> cUsrEst = new TableColumn<>("Estado");
        cUsrEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        cUsrEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        cUsrEst.setMaxWidth(100);
        tblUsuarios.getColumns().addAll(cUsrId, cUsrNom, cUsrEmp, cUsrRol, cUsrEst);

        VBox boxUsr = tabCard(tblUsuarios, btnNuevoUsr, btnEditarUsr, btnElimUsr, btnRestUsr);

        TabPane tabs = new TabPane(
                new Tab("Empleados", boxEmp),
                new Tab("Veterinarios", boxVet),
                new Tab("Usuarios del Sistema", boxUsr)
        );
        tabs.setTabClosingPolicy(TabPane.TabClosingPolicy.UNAVAILABLE);
        VBox.setVgrow(tabs, Priority.ALWAYS);

        getChildren().addAll(header, tabs);
    }

    private VBox tabCard(TableView<?> tabla, Button nuevo, Button editar, Button eliminar, Button restaurar) {
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox bar = new HBox(8, nuevo, spacer, editar, eliminar, restaurar);
        bar.setAlignment(Pos.CENTER_LEFT);
        VBox box = new VBox(12, bar, tabla);
        box.getStyleClass().add("card");
        box.setPadding(new Insets(16));
        VBox.setVgrow(tabla, Priority.ALWAYS);
        return box;
    }

    public CheckBox getChkInactivos() {
        return chkInactivos;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public TableView<Empleado> getTblEmpleados() {
        return tblEmpleados;
    }

    public Button getBtnNuevoEmp() {
        return btnNuevoEmp;
    }

    public Button getBtnEditarEmp() {
        return btnEditarEmp;
    }

    public Button getBtnElimEmp() {
        return btnElimEmp;
    }

    public Button getBtnRestEmp() {
        return btnRestEmp;
    }

    public TableView<Veterinario> getTblVeterinarios() {
        return tblVeterinarios;
    }

    public Button getBtnNuevoVet() {
        return btnNuevoVet;
    }

    public Button getBtnEditarVet() {
        return btnEditarVet;
    }

    public Button getBtnElimVet() {
        return btnElimVet;
    }

    public Button getBtnRestVet() {
        return btnRestVet;
    }

    public TableView<Usuario> getTblUsuarios() {
        return tblUsuarios;
    }

    public Button getBtnNuevoUsr() {
        return btnNuevoUsr;
    }

    public Button getBtnEditarUsr() {
        return btnEditarUsr;
    }

    public Button getBtnElimUsr() {
        return btnElimUsr;
    }

    public Button getBtnRestUsr() {
        return btnRestUsr;
    }
}

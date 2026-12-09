package com.vetcare.model;

public class Veterinario {

    // Campos de Identificación Profesional y Estado
    private int idVeterinario;
    private Integer codigoColegiado;
    private boolean estado;

    // Campos de Vínculo con el Empleado
    private String numIdentidadEmpleado;
    private String nombreVeterinario;

    // Campos de Especialidad Médica
    private int idEspecialidad;
    private String nombreEspecialidad;

    public int getIdVeterinario() {
        return idVeterinario;
    }

    public void setIdVeterinario(int idVeterinario) {
        this.idVeterinario = idVeterinario;
    }

    public Integer getCodigoColegiado() {
        return codigoColegiado;
    }

    public void setCodigoColegiado(Integer codigoColegiado) {
        this.codigoColegiado = codigoColegiado;
    }

    public boolean isEstado() {
        return estado;
    }

    public void setEstado(boolean estado) {
        this.estado = estado;
    }

    public String getNumIdentidadEmpleado() {
        return numIdentidadEmpleado;
    }

    public void setNumIdentidadEmpleado(String numIdentidadEmpleado) {
        this.numIdentidadEmpleado = numIdentidadEmpleado;
    }

    public String getNombreVeterinario() {
        return nombreVeterinario;
    }

    public void setNombreVeterinario(String nombreVeterinario) {
        this.nombreVeterinario = nombreVeterinario;
    }

    public int getIdEspecialidad() {
        return idEspecialidad;
    }

    public void setIdEspecialidad(int idEspecialidad) {
        this.idEspecialidad = idEspecialidad;
    }

    public String getNombreEspecialidad() {
        return nombreEspecialidad;
    }

    public void setNombreEspecialidad(String nombreEspecialidad) {
        this.nombreEspecialidad = nombreEspecialidad;
    }

    @Override
    public String toString() {
        return "Dr. " + nombreVeterinario + " (" + nombreEspecialidad + ")";
    }
}

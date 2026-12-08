package com.vetcare.model;

import java.time.LocalDate;
import java.time.LocalTime;

public class Cita {

    // Datos principales de la cita.
    private int idCita;
    private LocalDate fechaCita;
    private LocalTime horaCita;
    private String motivo;
    private String observaciones;
    private boolean activo;

    // Información del paciente y su dueño.
    private String codigoPaciente;
    private String nombrePaciente;
    private String nombreCliente;

    // Asignación del veterinario.
    private int idVeterinario;
    private String nombreVeterinario;

    // Control de estado y agenda.
    private int idEstadoCita;
    private String estadoCita;
    private boolean bloqueaHorario;

    // Información adicional del registro.
    private long idUsuario; // El ID del usuario del sistema (recepcionista o administrador) que creó o registró la cita.
    private String nombreUsuario; // El nombre de usuario (login) de quien agendó la cita.

    public int getIdCita() {
        return idCita;
    }

    public void setIdCita(int idCita) {
        this.idCita = idCita;
    }

    public LocalDate getFechaCita() {
        return fechaCita;
    }

    public void setFechaCita(LocalDate fechaCita) {
        this.fechaCita = fechaCita;
    }

    public LocalTime getHoraCita() {
        return horaCita;
    }

    public void setHoraCita(LocalTime horaCita) {
        this.horaCita = horaCita;
    }

    public String getMotivo() {
        return motivo;
    }

    public void setMotivo(String motivo) {
        this.motivo = motivo;
    }

    public String getObservaciones() {
        return observaciones;
    }

    public void setObservaciones(String observaciones) {
        this.observaciones = observaciones;
    }

    public boolean isActivo() {
        return activo;
    }

    public void setActivo(boolean activo) {
        this.activo = activo;
    }

    public String getCodigoPaciente() {
        return codigoPaciente;
    }

    public void setCodigoPaciente(String codigoPaciente) {
        this.codigoPaciente = codigoPaciente;
    }

    public String getNombrePaciente() {
        return nombrePaciente;
    }

    public void setNombrePaciente(String nombrePaciente) {
        this.nombrePaciente = nombrePaciente;
    }

    public String getNombreCliente() {
        return nombreCliente;
    }

    public void setNombreCliente(String nombreCliente) {
        this.nombreCliente = nombreCliente;
    }

    public int getIdVeterinario() {
        return idVeterinario;
    }

    public void setIdVeterinario(int idVeterinario) {
        this.idVeterinario = idVeterinario;
    }

    public String getNombreVeterinario() {
        return nombreVeterinario;
    }

    public void setNombreVeterinario(String nombreVeterinario) {
        this.nombreVeterinario = nombreVeterinario;
    }

    public int getIdEstadoCita() {
        return idEstadoCita;
    }

    public void setIdEstadoCita(int idEstadoCita) {
        this.idEstadoCita = idEstadoCita;
    }

    public String getEstadoCita() {
        return estadoCita;
    }

    public void setEstadoCita(String estadoCita) {
        this.estadoCita = estadoCita;
    }

    public boolean isBloqueaHorario() {
        return bloqueaHorario;
    }

    public void setBloqueaHorario(boolean bloqueaHorario) {
        this.bloqueaHorario = bloqueaHorario;
    }

    public long getIdUsuario() {
        return idUsuario;
    }

    public void setIdUsuario(long idUsuario) {
        this.idUsuario = idUsuario;
    }

    public String getNombreUsuario() {
        return nombreUsuario;
    }

    public void setNombreUsuario(String nombreUsuario) {
        this.nombreUsuario = nombreUsuario;
    }

    @Override
    public String toString() {
        return "#" + idCita + " · " + fechaCita + " " + horaCita + " - " + nombrePaciente;
    }
}

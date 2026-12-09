package com.vetcare.model;

import java.math.BigDecimal;
import java.time.LocalDate;

public class Paciente {

    // Campos de Identificación y Datos Generales
    private String codigoPaciente;
    private String nombre;
    private String apellido;
    private LocalDate fechaNacimiento;
    private BigDecimal pesoKg;
    private boolean nacimientoEstimado;
    private String descripcion;
    private boolean activo;

    // Campos de Relación con el Propietario
    private String idCliente;
    private String nombreCliente;

    // Campos de Clasificación Biológica y Características Físicas
    private int idEspecie;
    private String nombreEspecie;
    private int idRaza;
    private String nombreRaza;
    private int idSexo;
    private String nombreSexo;
    private int idColor;
    private String nombreColor;

    // Campos de Estado Clínico y Vital
    private int idEstadoEsterilizacion;
    private String nombreEstadoEsterilizacion;
    private int idEstadoPaciente;
    private String nombreEstadoPaciente;

    public String getCodigoPaciente() {
        return codigoPaciente;
    }

    public void setCodigoPaciente(String codigoPaciente) {
        this.codigoPaciente = codigoPaciente;
    }

    public String getNombre() {
        return nombre;
    }

    public void setNombre(String nombre) {
        this.nombre = nombre;
    }

    public String getApellido() {
        return apellido;
    }

    public void setApellido(String apellido) {
        this.apellido = apellido;
    }

    public LocalDate getFechaNacimiento() {
        return fechaNacimiento;
    }

    public void setFechaNacimiento(LocalDate fechaNacimiento) {
        this.fechaNacimiento = fechaNacimiento;
    }

    public BigDecimal getPesoKg() {
        return pesoKg;
    }

    public void setPesoKg(BigDecimal pesoKg) {
        this.pesoKg = pesoKg;
    }

    public boolean isNacimientoEstimado() {
        return nacimientoEstimado;
    }

    public void setNacimientoEstimado(boolean nacimientoEstimado) {
        this.nacimientoEstimado = nacimientoEstimado;
    }

    public String getDescripcion() {
        return descripcion;
    }

    public void setDescripcion(String descripcion) {
        this.descripcion = descripcion;
    }

    public boolean isActivo() {
        return activo;
    }

    public void setActivo(boolean activo) {
        this.activo = activo;
    }

    public String getIdCliente() {
        return idCliente;
    }

    public void setIdCliente(String idCliente) {
        this.idCliente = idCliente;
    }

    public String getNombreCliente() {
        return nombreCliente;
    }

    public void setNombreCliente(String nombreCliente) {
        this.nombreCliente = nombreCliente;
    }

    public int getIdEspecie() {
        return idEspecie;
    }

    public void setIdEspecie(int idEspecie) {
        this.idEspecie = idEspecie;
    }

    public String getNombreEspecie() {
        return nombreEspecie;
    }

    public void setNombreEspecie(String nombreEspecie) {
        this.nombreEspecie = nombreEspecie;
    }

    public int getIdRaza() {
        return idRaza;
    }

    public void setIdRaza(int idRaza) {
        this.idRaza = idRaza;
    }

    public String getNombreRaza() {
        return nombreRaza;
    }

    public void setNombreRaza(String nombreRaza) {
        this.nombreRaza = nombreRaza;
    }

    public int getIdSexo() {
        return idSexo;
    }

    public void setIdSexo(int idSexo) {
        this.idSexo = idSexo;
    }

    public String getNombreSexo() {
        return nombreSexo;
    }

    public void setNombreSexo(String nombreSexo) {
        this.nombreSexo = nombreSexo;
    }

    public int getIdColor() {
        return idColor;
    }

    public void setIdColor(int idColor) {
        this.idColor = idColor;
    }

    public String getNombreColor() {
        return nombreColor;
    }

    public void setNombreColor(String nombreColor) {
        this.nombreColor = nombreColor;
    }

    public int getIdEstadoEsterilizacion() {
        return idEstadoEsterilizacion;
    }

    public void setIdEstadoEsterilizacion(int idEstadoEsterilizacion) {
        this.idEstadoEsterilizacion = idEstadoEsterilizacion;
    }

    public String getNombreEstadoEsterilizacion() {
        return nombreEstadoEsterilizacion;
    }

    public void setNombreEstadoEsterilizacion(String nombreEstadoEsterilizacion) {
        this.nombreEstadoEsterilizacion = nombreEstadoEsterilizacion;
    }

    public int getIdEstadoPaciente() {
        return idEstadoPaciente;
    }

    public void setIdEstadoPaciente(int idEstadoPaciente) {
        this.idEstadoPaciente = idEstadoPaciente;
    }

    public String getNombreEstadoPaciente() {
        return nombreEstadoPaciente;
    }

    public void setNombreEstadoPaciente(String nombreEstadoPaciente) {
        this.nombreEstadoPaciente = nombreEstadoPaciente;
    }

    @Override
    public String toString() {
        return codigoPaciente + " - " + nombre + (nombreCliente != null ? " (" + nombreCliente + ")" : "");
    }
}

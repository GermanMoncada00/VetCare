package com.vetcare.dao;

import com.vetcare.config.DatabaseConnection;
import com.vetcare.model.Cita;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

public class CitaDAO {

    public List<Cita> listar(boolean incluirInactivos) throws SQLException {
        List<Cita> lista = new ArrayList<>();
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_listar(?)}")) {
            cs.setInt(1, incluirInactivos ? 1 : 0);
            try (ResultSet rs = cs.executeQuery()) {
                while (rs.next()) {
                    Cita c = new Cita();
                    c.setIdCita(rs.getInt("id_cita"));
                    Date fd = rs.getDate("fecha_cita");
                    if (fd != null) c.setFechaCita(fd.toLocalDate());
                    Time ht = rs.getTime("hora_cita");
                    if (ht != null) c.setHoraCita(ht.toLocalTime());
                    c.setMotivo(rs.getString("motivo"));
                    c.setObservaciones(rs.getString("observaciones"));
                    c.setActivo(rs.getInt("activo") == 1);
                    c.setCodigoPaciente(rs.getString("codigo_paciente"));
                    c.setNombrePaciente(rs.getString("nombre_paciente"));
                    c.setNombreCliente(rs.getString("nombre_cliente"));
                    c.setIdVeterinario(rs.getInt("id_veterinario"));
                    c.setNombreVeterinario(rs.getString("nombre_veterinario"));
                    c.setIdEstadoCita(rs.getInt("id_estado_cita"));
                    c.setEstadoCita(rs.getString("estado_cita"));
                    c.setBloqueaHorario(rs.getInt("bloquea_horario") == 1);
                    c.setIdUsuario(rs.getLong("id_usuario"));
                    c.setNombreUsuario(rs.getString("nombre_usuario"));
                    lista.add(c);
                }
            }
        }
        return lista;
    }

    public int insertar(Cita c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_insertar(?, ?, ?, ?, ?, ?, ?, ?, ?)}")) {
            if (c.getFechaCita() != null) cs.setDate(1, Date.valueOf(c.getFechaCita()));
            else cs.setNull(1, Types.DATE);
            if (c.getHoraCita() != null) cs.setTime(2, Time.valueOf(c.getHoraCita()));
            else cs.setNull(2, Types.TIME);
            cs.setString(3, c.getMotivo());
            cs.setString(4, c.getObservaciones());
            cs.setString(5, c.getCodigoPaciente());
            cs.setInt(6, c.getIdVeterinario());
            cs.setInt(7, c.getIdEstadoCita());
            cs.setLong(8, c.getIdUsuario());
            cs.registerOutParameter(9, Types.INTEGER);
            cs.execute();
            return cs.getInt(9);
        }
    }

    public void actualizar(Cita c) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_actualizar(?, ?, ?, ?, ?, ?, ?, ?)}")) {
            cs.setInt(1, c.getIdCita());
            if (c.getFechaCita() != null) cs.setDate(2, Date.valueOf(c.getFechaCita()));
            else cs.setNull(2, Types.DATE);
            if (c.getHoraCita() != null) cs.setTime(3, Time.valueOf(c.getHoraCita()));
            else cs.setNull(3, Types.TIME);
            cs.setString(4, c.getMotivo());
            cs.setString(5, c.getObservaciones());
            cs.setString(6, c.getCodigoPaciente());
            cs.setInt(7, c.getIdVeterinario());
            cs.setInt(8, c.getIdEstadoCita());
            cs.execute();
        }
    }

    public void cambiarEstado(int idCita, int idEstadoCita) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_cambiar_estado(?, ?)}")) {
            cs.setInt(1, idCita);
            cs.setInt(2, idEstadoCita);
            cs.execute();
        }
    }

    public void eliminar(int idCita) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_eliminar(?)}")) {
            cs.setInt(1, idCita);
            cs.execute();
        }
    }

    public void restaurar(int idCita) throws SQLException {
        try (Connection conn = DatabaseConnection.getConnection();
             CallableStatement cs = conn.prepareCall("{CALL sp_cita_restaurar(?)}")) {
            cs.setInt(1, idCita);
            cs.execute();
        }
    }
}

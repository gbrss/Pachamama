// Relay de la tarea 22 del M3 (docs/BACKLOG_MVP.md): reenvia cuadros entre
// los dos jugadores de una sala, identificada por un codigo de 6
// caracteres. No simula la partida ni valida su contenido
// (docs/PROTOCOLO_RED.md); el formato de los comandos adentro de cada
// cuadro es el mismo que en el lockstep local por ENet de la tarea 21.
//
// Protocolo de control sobre el primer cuadro de cada conexion (texto
// plano, UTF-8):
//   cliente -> servidor: "CREAR"
//   servidor -> cliente: "SALA:<codigo>"          (la sala queda esperando al otro jugador)
//   cliente -> servidor: "UNIRSE:<codigo>"
//   servidor -> cliente: "ERROR:<mensaje>"         (y cierra la conexion), o
//   servidor -> ambos:   "LISTO"                   (cuando la sala llega a 2 jugadores)
//
// De ahi en mas, cada cuadro que manda un jugador se reenvia tal cual al
// otro jugador de su sala.
package main

import (
	"io"
	"log"
	"net"
	"strings"
)

type conexionCliente struct {
	conn   net.Conn
	codigo string
}

type servidorRelay struct {
	salas *registroSalas
}

func nuevoServidorRelay() *servidorRelay {
	return &servidorRelay{salas: nuevoRegistroSalas()}
}

func (s *servidorRelay) atenderConexion(conn net.Conn) {
	defer conn.Close()
	cliente := &conexionCliente{conn: conn}

	primerCuadro, err := leerCuadro(conn)
	if err != nil {
		return
	}
	mensaje := string(primerCuadro)

	switch {
	case mensaje == "CREAR":
		sala := s.salas.crearSala(cliente)
		cliente.codigo = sala.codigo
		if err := escribirCuadro(conn, []byte("SALA:"+sala.codigo)); err != nil {
			s.salas.cerrarSala(sala.codigo)
			return
		}
	case strings.HasPrefix(mensaje, "UNIRSE:"):
		codigo := strings.TrimPrefix(mensaje, "UNIRSE:")
		sala, completa, err := s.salas.unirseSala(codigo, cliente)
		if err != nil {
			_ = escribirCuadro(conn, []byte("ERROR:"+err.Error()))
			return
		}
		cliente.codigo = sala.codigo
		if completa {
			s.avisarListo(sala.codigo)
		}
	default:
		_ = escribirCuadro(conn, []byte("ERROR:mensaje de control desconocido"))
		return
	}

	s.reenviarHastaDesconexion(cliente)
}

// avisarListo manda "LISTO" a los dos jugadores de la sala, apenas se
// completa con el segundo. El creador se entera recien aca de que ya puede
// empezar a mandar comandos de lockstep.
func (s *servidorRelay) avisarListo(codigo string) {
	for _, c := range s.salas.otrosJugadoresDeLaSala(codigo, nil) {
		if err := escribirCuadro(c.conn, []byte("LISTO")); err != nil {
			log.Printf("no se pudo avisar LISTO a un jugador de la sala %s: %v", codigo, err)
		}
	}
}

func (s *servidorRelay) reenviarHastaDesconexion(remitente *conexionCliente) {
	defer s.salas.cerrarSala(remitente.codigo)
	for {
		cuadro, err := leerCuadro(remitente.conn)
		if err != nil {
			if err != io.EOF {
				log.Printf("conexion de la sala %s cerrada: %v", remitente.codigo, err)
			}
			return
		}
		for _, otro := range s.salas.otrosJugadoresDeLaSala(remitente.codigo, remitente) {
			if err := escribirCuadro(otro.conn, cuadro); err != nil {
				log.Printf("no se pudo reenviar un cuadro en la sala %s: %v", remitente.codigo, err)
			}
		}
	}
}

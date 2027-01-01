// Registro de salas del relay: cada sala tiene un codigo de 6 caracteres
// (docs/PROTOCOLO_RED.md: "Codigo de sala de 6 caracteres para invitar sin
// cuentas en el MVP") y hasta 2 jugadores (todo el MVP asume
// Jugadores.new(2), ver docs/ESPECIFICACION_SIM.md). El relay no simula ni
// valida la partida: solo junta a los dos jugadores de una sala para que el
// resto del codigo les reenvie los cuadros que se manden entre si.
package main

import (
	"fmt"
	"math/rand"
	"sync"
)

const alfabetoCodigoSala = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" // sin 0/O ni 1/I, para que se lea facil en voz alta.
const largoCodigoSala = 6
const jugadoresPorSala = 2

type sala struct {
	codigo    string
	conexiones []*conexionCliente
}

type registroSalas struct {
	mu    sync.Mutex
	salas map[string]*sala
}

func nuevoRegistroSalas() *registroSalas {
	return &registroSalas{salas: make(map[string]*sala)}
}

func generarCodigoSala() string {
	letras := make([]byte, largoCodigoSala)
	for i := range letras {
		letras[i] = alfabetoCodigoSala[rand.Intn(len(alfabetoCodigoSala))]
	}
	return string(letras)
}

// crearSala arma una sala nueva con un codigo que no colisiona con ninguna
// sala abierta y agrega a conn como su primer jugador.
func (r *registroSalas) crearSala(conn *conexionCliente) *sala {
	r.mu.Lock()
	defer r.mu.Unlock()
	var codigo string
	for {
		codigo = generarCodigoSala()
		if _, existe := r.salas[codigo]; !existe {
			break
		}
	}
	s := &sala{codigo: codigo, conexiones: []*conexionCliente{conn}}
	r.salas[codigo] = s
	return s
}

// unirseSala agrega conn a la sala de ese codigo, si existe y todavia tiene
// lugar. Retorna la sala y si con este jugador quedo completa.
func (r *registroSalas) unirseSala(codigo string, conn *conexionCliente) (*sala, bool, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	s, existe := r.salas[codigo]
	if !existe {
		return nil, false, fmt.Errorf("no existe la sala %s", codigo)
	}
	if len(s.conexiones) >= jugadoresPorSala {
		return nil, false, fmt.Errorf("la sala %s ya esta completa", codigo)
	}
	s.conexiones = append(s.conexiones, conn)
	return s, len(s.conexiones) == jugadoresPorSala, nil
}

// cerrarSala saca la sala del registro, por ejemplo cuando un jugador se
// desconecta: la tarea 24 (desync/reconexion) decide que hacer con la otra
// punta, aca solo se evita que un codigo viejo siga "existiendo".
func (r *registroSalas) cerrarSala(codigo string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	delete(r.salas, codigo)
}

// otrosJugadoresDeLaSala retorna las conexiones de la sala del codigo dado
// salvo la del propio remitente, para reenviarles un cuadro.
func (r *registroSalas) otrosJugadoresDeLaSala(codigo string, remitente *conexionCliente) []*conexionCliente {
	r.mu.Lock()
	defer r.mu.Unlock()
	s, existe := r.salas[codigo]
	if !existe {
		return nil
	}
	otros := make([]*conexionCliente, 0, len(s.conexiones))
	for _, c := range s.conexiones {
		if c != remitente {
			otros = append(otros, c)
		}
	}
	return otros
}

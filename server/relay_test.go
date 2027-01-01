package main

import (
	"net"
	"testing"
	"time"
)

// iniciarRelayDePrueba levanta el relay en un puerto libre del loopback y
// lo cierra al terminar el test.
func iniciarRelayDePrueba(t *testing.T) string {
	t.Helper()
	escucha, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("no se pudo escuchar: %v", err)
	}
	t.Cleanup(func() { escucha.Close() })

	servidor := nuevoServidorRelay()
	go func() {
		for {
			conn, err := escucha.Accept()
			if err != nil {
				return
			}
			go servidor.atenderConexion(conn)
		}
	}()
	return escucha.Addr().String()
}

func conectar(t *testing.T, direccion string) net.Conn {
	t.Helper()
	conn, err := net.Dial("tcp", direccion)
	if err != nil {
		t.Fatalf("no se pudo conectar a %s: %v", direccion, err)
	}
	t.Cleanup(func() { conn.Close() })
	return conn
}

func esperarCuadro(t *testing.T, conn net.Conn) string {
	t.Helper()
	conn.SetReadDeadline(time.Now().Add(2 * time.Second))
	cuadro, err := leerCuadro(conn)
	if err != nil {
		t.Fatalf("no se pudo leer un cuadro: %v", err)
	}
	return string(cuadro)
}

func TestCrearYUnirseASala(t *testing.T) {
	direccion := iniciarRelayDePrueba(t)

	creador := conectar(t, direccion)
	if err := escribirCuadro(creador, []byte("CREAR")); err != nil {
		t.Fatalf("no se pudo mandar CREAR: %v", err)
	}
	respuesta := esperarCuadro(t, creador)
	if len(respuesta) != len("SALA:")+6 || respuesta[:5] != "SALA:" {
		t.Fatalf("respuesta inesperada a CREAR: %q", respuesta)
	}
	codigo := respuesta[5:]

	invitado := conectar(t, direccion)
	if err := escribirCuadro(invitado, []byte("UNIRSE:"+codigo)); err != nil {
		t.Fatalf("no se pudo mandar UNIRSE: %v", err)
	}

	if listo := esperarCuadro(t, creador); listo != "LISTO" {
		t.Fatalf("el creador esperaba LISTO, recibio %q", listo)
	}
	if listo := esperarCuadro(t, invitado); listo != "LISTO" {
		t.Fatalf("el invitado esperaba LISTO, recibio %q", listo)
	}
}

func TestReenviaCuadrosEntreLosDosJugadoresDeLaSala(t *testing.T) {
	direccion := iniciarRelayDePrueba(t)

	creador := conectar(t, direccion)
	escribirCuadro(creador, []byte("CREAR"))
	codigo := esperarCuadro(t, creador)[5:]

	invitado := conectar(t, direccion)
	escribirCuadro(invitado, []byte("UNIRSE:"+codigo))
	esperarCuadro(t, creador)
	esperarCuadro(t, invitado)

	if err := escribirCuadro(creador, []byte("hola desde el creador")); err != nil {
		t.Fatalf("no se pudo mandar el cuadro de prueba: %v", err)
	}
	recibido := esperarCuadro(t, invitado)
	if recibido != "hola desde el creador" {
		t.Fatalf("el invitado esperaba el cuadro del creador, recibio %q", recibido)
	}

	if err := escribirCuadro(invitado, []byte("hola desde el invitado")); err != nil {
		t.Fatalf("no se pudo mandar el cuadro de respuesta: %v", err)
	}
	recibido = esperarCuadro(t, creador)
	if recibido != "hola desde el invitado" {
		t.Fatalf("el creador esperaba el cuadro del invitado, recibio %q", recibido)
	}
}

func TestUnirseASalaInexistenteDaError(t *testing.T) {
	direccion := iniciarRelayDePrueba(t)

	cliente := conectar(t, direccion)
	escribirCuadro(cliente, []byte("UNIRSE:ZZZZZZ"))
	respuesta := esperarCuadro(t, cliente)
	if len(respuesta) < 6 || respuesta[:6] != "ERROR:" {
		t.Fatalf("esperaba un ERROR, recibio %q", respuesta)
	}
}

func TestUnirseASalaCompletaDaError(t *testing.T) {
	direccion := iniciarRelayDePrueba(t)

	creador := conectar(t, direccion)
	escribirCuadro(creador, []byte("CREAR"))
	codigo := esperarCuadro(t, creador)[5:]

	invitado := conectar(t, direccion)
	escribirCuadro(invitado, []byte("UNIRSE:"+codigo))
	esperarCuadro(t, creador)
	esperarCuadro(t, invitado)

	tercero := conectar(t, direccion)
	escribirCuadro(tercero, []byte("UNIRSE:"+codigo))
	respuesta := esperarCuadro(t, tercero)
	if len(respuesta) < 6 || respuesta[:6] != "ERROR:" {
		t.Fatalf("esperaba un ERROR para el tercer jugador, recibio %q", respuesta)
	}
}

func TestCodigosDeSalaSonDeSeisCaracteres(t *testing.T) {
	for i := 0; i < 20; i++ {
		codigo := generarCodigoSala()
		if len(codigo) != largoCodigoSala {
			t.Fatalf("codigo %q no tiene %d caracteres", codigo, largoCodigoSala)
		}
	}
}

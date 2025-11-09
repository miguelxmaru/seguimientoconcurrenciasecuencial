defmodule NodoClienteCocina do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_cocina

  defmodule Orden do
    defstruct [:id, :item, :prep_ms]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE COCINA")
    iniciar_nodo(@nodo_cliente)
    case establecer_conexion(@nodo_servidor) do
      true -> iniciar_produccion()
      false -> IO.puts("No se pudo conectar con el servidor")
    end
  end

  defp iniciar_nodo(nombre) do
    Node.start(nombre)
    Node.set_cookie(:my_cookie)
    IO.puts("Nodo cliente: #{nombre}")
  end

  defp establecer_conexion(nodo_remoto) do
    Node.connect(nodo_remoto)
  end

  defp iniciar_produccion() do
    IO.puts("Conectado al servidor #{@nodo_servidor}")

    ordenes = lista_ordenes()
    IO.puts("Enviando #{length(ordenes)} ordenes al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(ordenes)
    end)

    case respuesta do
      {:resultados_lote, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(ordenes) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:preparar_lote, ordenes}})

    receive do
      {:resultados_lote, sec, conc, speedup} -> {:resultados_lote, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("RESULTADOS SECUENCIAL:")
    Enum.each(resultados_sec, &IO.puts/1)

    IO.puts("RESULTADOS CONCURRENTE:")
    Enum.each(resultados_conc, &IO.puts/1)

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp lista_ordenes() do
    [
      %Orden{id: 1, item: "Cafe Americano", prep_ms: 500},
      %Orden{id: 2, item: "Capuchino", prep_ms: 800},
      %Orden{id: 3, item: "Sandwich", prep_ms: 1200},
      %Orden{id: 4, item: "Te Verde", prep_ms: 400},
      %Orden{id: 5, item: "Pastel", prep_ms: 600}
    ]
  end
end

NodoClienteCocina.main()

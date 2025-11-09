defmodule NodoClienteDescuentos do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_descuentos

  defmodule Carrito do
    defstruct [:id, :items, :cupon]
  end

  defmodule Item do
    defstruct [:nombre, :precio, :categoria]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE DESCUENTOS")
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

    carritos = generar_carritos(2_000)
    IO.puts("Enviando #{length(carritos)} carritos al servidor...")

    {tiempo, respuesta} = :timer.tc(fn ->
      enviar_y_recibir_lote(carritos)
    end)

    case respuesta do
      {:resultados_descuentos, resultados_sec, resultados_conc, speedup} ->
        mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo)
      {:error, mensaje} ->
        IO.puts("Error: #{mensaje}")
    end

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir_lote(carritos) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:aplicar_descuentos, carritos}})

    receive do
      {:resultados_descuentos, sec, conc, speedup} -> {:resultados_descuentos, sec, conc, speedup}
      {:error, mensaje} -> {:error, mensaje}
    after
      30_000 -> {:error, "Timeout"}
    end
  end

  defp mostrar_resultados(resultados_sec, resultados_conc, speedup, tiempo_total) do
    IO.puts("PRIMEROS 5 RESULTADOS SECUENCIAL:")
    Enum.take(resultados_sec, 5)
    |> Enum.each(fn {id, total} -> IO.puts("  #{id}: $#{total}") end)

    IO.puts("PRIMEROS 5 RESULTADOS CONCURRENTE:")
    Enum.take(resultados_conc, 5)
    |> Enum.each(fn {id, total} -> IO.puts("  #{id}: $#{total}") end)

    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Tiempo total cliente-servidor: #{tiempo_total / 1000} ms")
    IO.puts("Total carritos procesados: #{length(resultados_sec)}")
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_carritos(cantidad) do
    productos = [
      %Item{nombre: "Laptop", precio: 1000, categoria: :electronica},
      %Item{nombre: "Smartphone", precio: 500, categoria: :electronica},
      %Item{nombre: "Libro", precio: 30, categoria: :libros},
      %Item{nombre: "Tablet", precio: 300, categoria: :electronica},
      %Item{nombre: "Auriculares", precio: 80, categoria: :electronica}
    ]

    cupones = [nil, "DESCUENTO10", "DESCUENTO20", "BLACKFRIDAY"]

    Enum.map(1..cantidad, fn i ->
      num_items = :rand.uniform(5)
      items_seleccionados = Enum.take_random(productos, num_items)

      %Carrito{
        id: "CARRITO_#{i}",
        cupon: Enum.random(cupones),
        items: items_seleccionados
      }
    end)
  end
end

NodoClienteDescuentos.main()

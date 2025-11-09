defmodule NodoClientePrecios do
  @nodo_cliente :"cliente@localhost"
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_precios

  defmodule Producto do
    defstruct [:nombre, :stock, :precio_sin_iva, :iva]
  end

  def main() do
    IO.puts("INICIANDO CLIENTE DE PRECIOS")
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

    productos = generar_productos(50_000)
    IO.puts("Enviando #{length(productos)} productos al servidor...")

    {tiempo, resultados} = :timer.tc(fn ->
      enviar_y_recibir(productos)
    end)

    IO.puts("PRIMEROS 5 RESULTADOS:")
    Enum.take(resultados, 5)
    |> Enum.each(fn {nombre, precio} ->
      IO.puts("   #{nombre}: $#{:erlang.float_to_binary(precio, decimals: 2)}")
    end)

    IO.puts("Tiempo total: #{tiempo / 1000} ms")
    IO.puts("Total productos procesados: #{length(resultados)}")

    send({@nombre_proceso, @nodo_servidor}, {self(), :fin})
    recibir_fin()
  end

  defp enviar_y_recibir(productos) do
    send({@nombre_proceso, @nodo_servidor}, {self(), {:calcular_precios, productos}})

    receive do
      {:resultados_precios, resultados} -> resultados
      {:error, mensaje} ->
        IO.puts("Error del servidor: #{mensaje}")
        []
    after
      30_000 ->
        IO.puts("Timeout esperando respuesta del servidor")
        []
    end
  end

  defp recibir_fin() do
    receive do
      :fin -> IO.puts("Proceso terminado correctamente")
    after
      5_000 -> IO.puts("No se recibio confirmacion de fin")
    end
  end

  defp generar_productos(cantidad) do
    Enum.map(1..cantidad, fn i ->
      %Producto{
        nombre: "Producto_#{i}",
        stock: :rand.uniform(100),
        precio_sin_iva: :rand.uniform(1000) + 0.99,
        iva: Enum.random([0.0, 0.04, 0.10, 0.21])
      }
    end)
  end
end

NodoClientePrecios.main()

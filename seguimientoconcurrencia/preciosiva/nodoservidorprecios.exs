defmodule NodoServidorPrecios do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_precios

  def main() do
    IO.puts("INICIANDO SERVIDOR DE PRECIOS")
    iniciar_nodo(@nodo_servidor)
    registrar_servicio(@nombre_proceso)
    procesar_mensajes()
  end

  defp iniciar_nodo(nombre) do
    Node.start(nombre)
    Node.set_cookie(:my_cookie)
    IO.puts("Nodo servidor: #{nombre}")
  end

  defp registrar_servicio(nombre_servicio) do
    Process.register(self(), nombre_servicio)
    IO.puts("Servicio registrado: #{nombre_servicio}")
  end

  defp procesar_mensajes() do
    receive do
      {productor, :fin} ->
        IO.puts("Recibido mensaje de fin")
        send(productor, :fin)

      {productor, {:calcular_precios, productos}} ->
        IO.puts("Calculando precios para #{length(productos)} productos...")
        respuesta = calcular_precios_lote(productos)
        send(productor, {:resultados_precios, respuesta})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp calcular_precios_lote(productos) do
    Enum.map(productos, fn producto ->
      precio_final = producto.precio_sin_iva * (1 + producto.iva)
      {producto.nombre, precio_final}
    end)
  end
end

NodoServidorPrecios.main()

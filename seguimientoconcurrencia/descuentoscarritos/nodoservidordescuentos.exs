defmodule NodoServidorDescuentos do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_descuentos

  def main() do
    IO.puts("INICIANDO SERVIDOR DE DESCUENTOS")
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

      {productor, {:aplicar_descuentos, carritos}} ->
        IO.puts("Aplicando descuentos a #{length(carritos)} carritos...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> procesar_secuencial(carritos) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> procesar_concurrente(carritos) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_descuentos, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp aplicar_descuentos(carrito) do
    :timer.sleep(Enum.random(5..15))

    total_sin_descuento = calcular_total_sin_descuento(carrito.items)
    total_con_descuento = total_sin_descuento
    |> aplicar_descuento_categoria(carrito.items)
    |> aplicar_descuento_cupon(carrito.cupon)

    {carrito.id, Float.round(total_con_descuento, 2)}
  end

  defp calcular_total_sin_descuento(items) do
    Enum.reduce(items, 0, fn item, acc -> acc + item.precio end)
  end

  defp aplicar_descuento_categoria(total, items) do
    descuento_electronica = items
    |> Enum.filter(&(&1.categoria == :electronica))
    |> Enum.reduce(0, fn item, acc -> acc + (item.precio * 0.10) end)

    total - descuento_electronica
  end

  defp aplicar_descuento_cupon(total, cupon) do
    case cupon do
      "DESCUENTO10" -> total * 0.90
      "DESCUENTO20" -> total * 0.80
      "BLACKFRIDAY" -> total * 0.70
      _ -> total
    end
  end

  defp procesar_secuencial(carritos) do
    Enum.map(carritos, &aplicar_descuentos/1)
  end

  defp procesar_concurrente(carritos) do
    Enum.map(carritos, fn carrito ->
      Task.async(fn -> aplicar_descuentos(carrito) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorDescuentos.main()

defmodule NodoServidorResenas do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_resenas

  def main() do
    IO.puts("INICIANDO SERVIDOR DE RESENAS")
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

      {productor, {:limpiar_resenas, resenas}} ->
        IO.puts("Limpiando #{length(resenas)} resenas...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> limpiar_secuencial(resenas) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> limpiar_concurrente(resenas) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_resenas, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp limpiar_resena(resena) do
    :timer.sleep(Enum.random(5..15))

    texto_limpio = resena.texto
    |> String.downcase()
    |> quitar_tildes()
    |> quitar_stopwords()

    {resena.id, texto_limpio}
  end

  defp quitar_tildes(texto) do
    texto
    |> String.replace("á", "a")
    |> String.replace("é", "e")
    |> String.replace("í", "i")
    |> String.replace("ó", "o")
    |> String.replace("ú", "u")
  end

  defp quitar_stopwords(texto) do
    stopwords = ~w(el la los las un una de del al y e o u a en con para por)
    palabras = String.split(texto)

    palabras
    |> Enum.reject(&(&1 in stopwords))
    |> Enum.join(" ")
  end

  defp limpiar_secuencial(resenas) do
    Enum.map(resenas, &limpiar_resena/1)
  end

  defp limpiar_concurrente(resenas) do
    Enum.map(resenas, fn resena ->
      Task.async(fn -> limpiar_resena(resena) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorResenas.main()

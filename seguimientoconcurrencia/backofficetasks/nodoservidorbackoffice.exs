defmodule NodoServidorBackoffice do
  @nodo_servidor :"servidor@localhost"
  @nombre_proceso :servicio_backoffice

  def main() do
    IO.puts("INICIANDO SERVIDOR DE BACKOFFICE")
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

      {productor, {:ejecutar_tareas, tareas}} ->
        IO.puts("Ejecutando #{length(tareas)} tareas de backoffice...")
        {tiempo_sec, resultados_sec} = :timer.tc(fn -> ejecutar_secuencial(tareas) end)
        {tiempo_conc, resultados_conc} = :timer.tc(fn -> ejecutar_concurrente(tareas) end)

        speedup = tiempo_sec / tiempo_conc

        send(productor, {:resultados_tareas, resultados_sec, resultados_conc, speedup})
        procesar_mensajes()

      {productor, mensaje} ->
        IO.puts("Mensaje desconocido: #{inspect(mensaje)}")
        send(productor, {:error, "Mensaje desconocido"})
        procesar_mensajes()
    end
  end

  defp ejecutar_tarea(tarea) do
    tiempo = case tarea do
      :reindex -> 100
      :purge_cache -> 50
      :build_sitemap -> 80
      :backup_db -> 120
      :cleanup_logs -> 30
      :generate_reports -> 90
      _ -> 60
    end

    :timer.sleep(tiempo)
    IO.puts("OK #{tarea}")
    tarea
  end

  defp ejecutar_secuencial(tareas) do
    Enum.map(tareas, &ejecutar_tarea/1)
  end

  defp ejecutar_concurrente(tareas) do
    Enum.map(tareas, fn tarea ->
      Task.async(fn -> ejecutar_tarea(tarea) end)
    end)
    |> Task.await_many()
  end
end

NodoServidorBackoffice.main()

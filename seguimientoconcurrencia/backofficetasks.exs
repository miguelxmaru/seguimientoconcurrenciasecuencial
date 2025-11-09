defmodule BackofficeTasks do
  # Tareas con sus tiempos de ejecución simulados
  @tareas [
    {:reindex, 100},
    {:purge_cache, 50},
    {:build_sitemap, 80},
    {:backup_db, 120},
    {:cleanup_logs, 30},
    {:generate_reports, 90}
  ]

  def ejecutar_tarea(tarea) do
    {nombre, tiempo} = tarea
    :timer.sleep(tiempo)
    IO.puts("OK #{nombre}")
    nombre
  end

  # Versión secuencial - ejecuta una tras otra
  def ejecutar_secuencial(tareas) do
    Enum.map(tareas, &ejecutar_tarea/1)
  end

  # Versión concurrente - ejecuta todas en paralelo
  def ejecutar_concurrente(tareas) do
    Enum.map(tareas, fn tarea ->
      Task.async(fn -> ejecutar_tarea(tarea) end)
    end)
    |> Task.await_many()
  end

  def iniciar do
    IO.puts("TAREAS DIARIAS DE BACKOFFICE")
    IO.puts("Tareas: #{inspect(@tareas)}")

    IO.puts("\nEJECUCIÓN SECUENCIAL:")
    {tiempo_sec, _} = :timer.tc(fn -> ejecutar_secuencial(@tareas) end)

    IO.puts("\nEJECUCIÓN CONCURRENTE:")
    {tiempo_conc, _} = :timer.tc(fn -> ejecutar_concurrente(@tareas) end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("\nSpeedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

BackofficeTasks.iniciar()

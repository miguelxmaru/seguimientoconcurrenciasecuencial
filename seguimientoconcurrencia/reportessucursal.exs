defmodule ReportesSucursal do
  defmodule Sucursal do
    defstruct [:id, :ventas_diarias]
  end

  def generar_reporte(%Sucursal{id: id, ventas_diarias: ventas}) do

    tiempo_procesamiento = Enum.random(50..120)
    :timer.sleep(tiempo_procesamiento)

    total_ventas = Enum.sum(ventas)
    promedio_ventas = total_ventas / max(length(ventas), 1)
    top_items = ventas |> Enum.sort(&(&1 >= &2)) |> Enum.take(3)

    %{
      id: id,
      total_ventas: total_ventas,
      promedio_ventas: Float.round(promedio_ventas, 2),
      top_3_items: top_items,
      tiempo_procesamiento: tiempo_procesamiento
    }
  end

  # Versión secuencial - un reporte tras otro
  def reportes_secuencial(sucursales) do
    Enum.map(sucursales, &generar_reporte/1)
  end

  # Versión concurrente - todos los reportes en paralelo
  def reportes_concurrente(sucursales) do
    Enum.map(sucursales, fn sucursal ->
      Task.async(fn -> generar_reporte(sucursal) end)
    end)
    |> Task.await_many()
  end

  # Lista de sucursales de ejemplo
  def lista_sucursales do
    [
      %Sucursal{
        id: "S001",
        ventas_diarias: [1200, 850, 2300, 1500, 1800, 950, 2100]
      },
      %Sucursal{
        id: "S002",
        ventas_diarias: [800, 1200, 650, 900, 1100, 1300, 750]
      },
      %Sucursal{
        id: "S003",
        ventas_diarias: [3000, 2500, 2800, 3200, 1900, 2700, 3100]
      },
      %Sucursal{
        id: "S004",
        ventas_diarias: [500, 700, 600, 800, 750, 650, 900]
      }
    ]
  end

  def iniciar do
    sucursales = lista_sucursales()

    IO.puts("GENERACIÓN DE REPORTES POR SUCURSAL")

    IO.puts("\nSUCURSALES A PROCESAR:")
    Enum.each(sucursales, fn %Sucursal{id: id, ventas_diarias: ventas} ->
      IO.puts("  #{id}: #{length(ventas)} días de ventas")
    end)

    IO.puts("\n" |> String.duplicate(3))
    IO.puts("REPORTES SECUENCIALES:")
    {tiempo_sec, reportes_sec} = :timer.tc(fn -> reportes_secuencial(sucursales) end)

    Enum.each(reportes_sec, fn reporte ->
      IO.puts("  Sucursal #{reporte.id}:")
      IO.puts("    Total ventas: $#{reporte.total_ventas}")
      IO.puts("    Promedio: $#{reporte.promedio_ventas}")
      IO.puts("    Top 3: #{inspect(reporte.top_3_items)}")
      IO.puts("    Tiempo: #{reporte.tiempo_procesamiento}ms")
    end)

    IO.puts("\n" |> String.duplicate(3))
    IO.puts("REPORTES CONCURRENTES:")
    {tiempo_conc, reportes_conc} = :timer.tc(fn -> reportes_concurrente(sucursales) end)

    Enum.each(reportes_conc, fn reporte ->
      IO.puts("  Sucursal #{reporte.id}:")
      IO.puts("    Total ventas: $#{reporte.total_ventas}")
      IO.puts("    Promedio: $#{reporte.promedio_ventas}")
      IO.puts("    Top 3: #{inspect(reporte.top_3_items)}")
      IO.puts("    Tiempo: #{reporte.tiempo_procesamiento}ms")
    end)

    # Calcular speedup
    speedup = tiempo_sec / tiempo_conc

    IO.puts("\n" |> String.duplicate(4))
    IO.puts("RESUMEN DE PERFORMANCE:")
    IO.puts("Tiempo secuencial: #{tiempo_sec / 1000} ms")
    IO.puts("Tiempo concurrente: #{tiempo_conc / 1000} ms")
    IO.puts("Speedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
    IO.puts("Total sucursales: #{length(sucursales)}")
  end
end

ReportesSucursal.iniciar()

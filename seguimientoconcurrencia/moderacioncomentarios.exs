defmodule ModeracionComentarios do
  defmodule Comentario do
    defstruct [:id, :texto]
  end

  @palabras_prohibidas ~w(spam ofensa publicidad estafa)

  def moderar_comentario(%Comentario{id: id, texto: texto}) do
    :timer.sleep(Enum.random(5..12))

    resultado = if aprobar_comentario?(texto) do
      :aprobado
    else
      :rechazado
    end

    {id, resultado}
  end

  defp aprobar_comentario?(texto) do
    # Regla 1: No palabras prohibidas
    sin_prohibidas = not Enum.any?(@palabras_prohibidas, &String.contains?(texto, &1))

    # Regla 2: Longitud mínima
    longitud_ok = String.length(texto) >= 5

    # Regla 3: No muchos links
    sin_muchos_links = not String.contains?(texto, "http://") and not String.contains?(texto, "https://")

    sin_prohibidas and longitud_ok and sin_muchos_links
  end

  # Versión secuencial
  def moderar_secuencial(comentarios) do
    Enum.map(comentarios, &moderar_comentario/1)
  end

  # Versión concurrente
  def moderar_concurrente(comentarios) do
    Enum.map(comentarios, fn comentario ->
      Task.async(fn -> moderar_comentario(comentario) end)
    end)
    |> Task.await_many()
  end

  def lista_comentarios do
    [
      %Comentario{id: 1, texto: "Excelente producto, muy buena calidad"},
      %Comentario{id: 2, texto: "spam publicidad gratis"},
      %Comentario{id: 3, texto: "ok"},
      %Comentario{id: 4, texto: "Visita http://miweb.com para más info"},
      %Comentario{id: 5, texto: "Me encantó, lo recomiendo totalmente"}
    ]
  end

  def iniciar do
    comentarios = lista_comentarios()

    IO.puts("MODERACIÓN SECUENCIAL:")
    {tiempo_sec, resultados_sec} = :timer.tc(fn -> moderar_secuencial(comentarios) end)
    Enum.each(resultados_sec, fn {id, resultado} -> IO.puts("  #{id}: #{resultado}") end)

    IO.puts("\nMODERACIÓN CONCURRENTE:")
    {tiempo_conc, resultados_conc} = :timer.tc(fn -> moderar_concurrente(comentarios) end)
    Enum.each(resultados_conc, fn {id, resultado} -> IO.puts("  #{id}: #{resultado}") end)

    speedup = tiempo_sec / tiempo_conc
    IO.puts("\nSpeedup: #{:erlang.float_to_binary(speedup, decimals: 2)}x")
  end
end

ModeracionComentarios.iniciar()

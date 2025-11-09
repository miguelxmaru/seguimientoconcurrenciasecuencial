defmodule LimpiezaResenas do
  defmodule Review do
    defstruct [:id, :texto]
  end

  @stopwords ~w(el la los las un una unos unas de del al y e o u a en con para por sin sobre entre hacia durante según)

  def limpiar_resena(%Review{id: id, texto: texto}) do
    :timer.sleep(Enum.random(5..15))

    texto_limpio = texto
    |> String.downcase()
    |> quitar_tildes()
    |> quitar_stopwords()

    {id, texto_limpio}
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
    String.split(texto)
    |> Enum.reject(&(&1 in @stopwords))
    |> Enum.join(" ")
  end

  # Secuencial
  def limpiar_secuencial(resenas) do
    Enum.map(resenas, &limpiar_resena/1)
  end

  # Concurrente
  def limpiar_concurrente(resenas) do
    Enum.map(resenas, fn resena ->
      Task.async(fn -> limpiar_resena(resena) end)
    end)
    |> Task.await_many()
  end

  def lista_resenas do
    [
      %Review{id: 1, texto: "El producto es EXCELENTE y de alta CALIDAD"},
      %Review{id: 2, texto: "No me gustó para NADA el servicio"},
      %Review{id: 3, texto: "Increíble relación calidad-precio"}
    ]
  end

  def iniciar do
    resenas = lista_resenas()

    # Medir speedup simple
    {tiempo_sec, resultado_sec} = :timer.tc(fn -> limpiar_secuencial(resenas) end)
    {tiempo_conc, resultado_conc} = :timer.tc(fn -> limpiar_concurrente(resenas) end)

    IO.puts("RESULTADOS SECUENCIAL:")
    Enum.each(resultado_sec, &IO.inspect/1)

    IO.puts("RESULTADOS CONCURRENTE:")
    Enum.each(resultado_conc, &IO.inspect/1)

    IO.puts("Speedup: #{tiempo_sec / tiempo_conc}")
  end
end

LimpiezaResenas.iniciar()

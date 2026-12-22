# frozen_string_literal: true

# Dibuja una roseta de ñandutí (encaje paraguayo) en SVG: hilos radiales, anillos tejidos,
# pétalos y borde de ondas. Cada gema usa otra cantidad de rayos y otros pétalos.
class Nanduti
  def initialize(spokes:, petals:, size: 900, stroke: 1.6)
    @spokes = spokes
    @petals = petals
    @size = size
    @stroke = stroke
    @radius = (size / 2.0) - 12
  end

  def svg
    <<~SVG
      <svg class="lace" viewBox="#{[-@size / 2, -@size / 2, @size, @size].join(' ')}" aria-hidden="true" fill="none"
        stroke="currentColor" stroke-width="#{@stroke}" stroke-linejoin="round" stroke-linecap="round">
        #{[threads, weave(0.1, 0.24, 7), flowers(0.24, 0.56), weave(0.56, 0.62, 3), diamonds(0.62, 0.8),
           weave(0.8, 0.84, 2), scallops].join("\n  ")}
      </svg>
    SVG
  end

  def favicon(color)
    star = petal_paths(0.12, 0.8, 8, 0.3).map { |d| %(<path d="#{d}" fill="#fff"/>) }.join
    %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="-32 -32 64 64"><circle r="32" fill="#{color}"/>#{star}</svg>)
  end

  private

  def point(fraction, turn)
    angle = turn * 2 * Math::PI
    [(Math.sin(angle) * fraction * @radius).round(1), (-Math.cos(angle) * fraction * @radius).round(1)].join(" ")
  end

  def threads
    d = Array.new(@spokes) { |i| "M#{point(0.03, i.fdiv(@spokes))}L#{point(0.92, i.fdiv(@spokes))}" }.join
    %(<path d="#{d}" opacity=".75"/>)
  end

  # Zigzag que pasa por arriba y por abajo de cada hilo radial.
  def weave(from, to, rings)
    d = Array.new(rings) do |ring|
      base = from + ((to - from) * ring / rings)
      step = (to - from) / rings
      points = Array.new(@spokes) { |i| point(base + (i.even? ? 0 : step), i.fdiv(@spokes)) }
      "M#{points.join('L')}Z"
    end.join
    %(<path d="#{d}"/>)
  end

  def petal_paths(from, to, count, width)
    Array.new(count) do |i|
      center = i.fdiv(count)
      half = width / count
      middle = (from + to) / 2
      "M#{point(from, center)}Q#{point(middle, center - half)} #{point(to, center)}" \
        "Q#{point(middle, center + half)} #{point(from, center)}Z"
    end
  end

  def flowers(from, to)
    filled = petal_paths(from, to, @petals, 0.62).map { |d| %(<path d="#{d}" fill="currentColor" fill-opacity=".92"/>) }
    outlines = [0.8, 0.95].flat_map { |width| petal_paths(from, to + 0.02, @petals, width) }
    %(#{filled.join}<path d="#{outlines.join}"/>)
  end

  def diamonds(from, to)
    count = @petals * 2
    middle = (from + to) / 2
    d = Array.new(count) do |i|
      center = (i + 0.5) / count
      half = 0.3 / count
      "M#{[point(from + 0.015, center), point(middle, center + half), point(to - 0.015, center),
           point(middle, center - half)].join('L')}Z"
    end.join
    %(<path d="#{d}" fill="currentColor" fill-opacity=".92"/>)
  end

  def scallops
    count = @petals * 2
    d = [0.9, 0.95, 1.0].map do |edge|
      Array.new(count) do |i|
        peak = point((edge * 2) - 0.84, (i + 0.5) / count)
        "M#{point(0.84, i.fdiv(count))}Q#{peak} #{point(0.84, (i + 1.0) / count)}"
      end.join
    end.join
    %(<path d="#{d}"/>)
  end
end

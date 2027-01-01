# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2017-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require_relative '../test__helper'
require_relative '../../objects/endpoint/ep_graph'

class GraphTest < Minitest::Test
  def test_renders_svg
    endpoint = Class.new do
      def history
        [
          { time: Time.now - 16_000, msec: 120, code: 200 },
          { time: Time.now - 12_000, msec: 4000, code: 200 },
          { time: Time.now - 4800, msec: 210, code: 200 },
          { time: Time.now - 2400, msec: 110, code: 200 },
          { time: Time.now - 1800, msec: 210, code: 503 },
          { time: Time.now - 320, msec: 107, code: 200 },
          { time: Time.now - 220, msec: 210, code: 200 },
          { time: Time.now - 60, msec: 450, code: 503 },
          { time: Time.now, msec: 75, code: 200 }
        ]
      end
    end.new
    target = File.join(Dir.pwd, 'target')
    FileUtils.mkdir_p(target)
    svg = EpGraph.new(endpoint).to_svg
    File.write(File.join(target, 'graph.svg'), svg)
    assert_includes(svg, '<svg')
  end

  def test_calculates_avg
    endpoint = Class.new do
      def history
        [
          { time: Time.now - 180, msec: 1298, code: 200 },
          { time: Time.now - 120, msec: 217, code: 200 },
          { time: Time.now - 60, msec: 451, code: 503 },
          { time: Time.now, msec: 75, code: 200 }
        ]
      end
    end.new
    assert_equal(510, EpGraph.new(endpoint).avg)
  end

  def test_renders_svg_when_response_times_are_equal
    endpoint = Class.new do
      def history
        [
          { time: Time.now - 3000, msec: 120, code: 200 },
          { time: Time.now - 1000, msec: 120, code: 200 }
        ]
      end
    end.new
    svg = EpGraph.new(endpoint).to_svg
    assert_equal(2, svg.scan('<circle').size, "Both dots expected in SVG: #{svg}")
    assert_includes(svg, 'cy="50"', "Flat series must sit halfway down the plot: #{svg}")
    refute_includes(svg, 'NaN', "No NaN coordinates allowed: #{svg}")
  end

  def test_renders_svg_when_single_ping_has_positive_duration
    endpoint = Class.new do
      def history
        [{ time: Time.now - 2000, msec: 120, code: 200 }]
      end
    end.new
    svg = EpGraph.new(endpoint).to_svg
    assert_includes(svg, '<circle', 'dot missing from SVG output')
    assert_includes(svg, 'cy="50"', "Single ping must sit halfway down the plot: #{svg}")
    refute_includes(svg, 'NaN', "No NaN coordinates allowed: #{svg}")
  end

  def test_renders_svg_when_all_points_filtered_as_outliers
    endpoint = Class.new do
      def history
        [
          { time: Time.now - rand(100), msec: 0, code: 200 },
          { time: Time.now, msec: 0, code: 200 }
        ]
      end
    end.new
    svg = EpGraph.new(endpoint).to_svg
    assert_includes(svg, '<svg', 'SVG element missing from output')
    refute_includes(svg, 'average-line', "average group must be absent when no points are plotted: #{svg}")
  end
end

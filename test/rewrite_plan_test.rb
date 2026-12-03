#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "pathname"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class RewritePlanTest < Minitest::Test
  def test_rewrite_plan_unchanged
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      Zip::File.open(zip_path.to_s, create: true) do |zip|
        zip.get_output_stream("keep.txt") { |io| io.write("k") }
      end

      classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["missing"])
      plan = ClnZip::RewritePlan.build(zip_path, classifier: classifier)

      refute plan[:changed]
      assert_equal 0, plan[:removed]
      assert_equal 1, plan[:kept]
    end
  end

  def test_rewrite_plan_changed
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      Zip::File.open(zip_path.to_s, create: true) do |zip|
        zip.get_output_stream("drop/me.txt") { |io| io.write("x") }
        zip.get_output_stream("keep.txt") { |io| io.write("y") }
      end

      classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["drop"])
      plan = ClnZip::RewritePlan.build(zip_path, classifier: classifier)

      assert plan[:changed]
      assert_includes plan[:removed_names], "drop/me.txt"
    end
  end
end
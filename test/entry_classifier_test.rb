#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "pathname"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class EntryClassifierTest < Minitest::Test
  def test_classifier_dir_nested_anywhere
    classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["b/c"])
    assert classifier.prune?("a/b/c/d.txt")
    refute classifier.prune?("a/b/x.txt")
  end

  def test_classifier_dir_root_anchor
    classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["/b/c"])
    refute classifier.prune?("a/b/c/d.txt")
    assert classifier.prune?("b/c/e.txt")
  end

  def test_entry_decision_data_define
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      Zip::File.open(zip_path.to_s, create: true) do |zip|
        zip.get_output_stream("a/b/c/d.txt") { |io| io.write("x") }
        zip.get_output_stream("keep.txt") { |io| io.write("y") }
      end

      classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["b/c"])
      decisions = classifier.each_decision(zip_path.to_s).to_a
      pruned = decisions.find { |d| d.entry == "a/b/c/d.txt" }
      assert_instance_of ClnZip::EntryDecision, pruned
      assert_equal :prune, pruned.decision
    end
  end
end
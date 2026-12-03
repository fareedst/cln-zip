#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

require_relative "../cln-zip"

class LibraryLoadTest < Minitest::Test
  def test_top_level_aliases_match_cln_zip_namespace
    assert_equal ClnZip::ZipTreePruner, ZipTreePruner
    assert_equal ClnZip::GitignoreRuleSet, GitignoreRuleSet
    assert_same ClnZip::Reporter, Reporter
  end

  def test_public_library_modules
    assert ClnZip::RewritePlan.respond_to?(:build)
    assert ClnZip::EntryDecision.members.include?(:entry)
    assert ClnZip::EntryClassifier.instance_methods.include?(:each_decision)
  end
end
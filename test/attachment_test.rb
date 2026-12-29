require "test_helper"
require "tmpdir"

class AttachmentTest < Test::Unit::TestCase
  def attachments(value)
    card = Vcard::Vcard.decode("BEGIN:VCARD\nVERSION:3.0\nN:a;b\nPHOTO;VALUE=uri:#{value}\nURL:#{value}\nEND:VCARD\n").first
    [card.photos.first, card.url]
  end

  def assert_refused(value)
    attachments(value).each do |attachment|
      assert_equal(value, attachment.uri)
      assert_raise(::Vcard::UnsupportedError, value) { attachment.to_io }
      assert_raise(::Vcard::UnsupportedError, value) { attachment.to_s }
    end
  end

  def test_uri_is_not_a_command
    Dir.mktmpdir do |dir|
      marker = File.join(dir, "marker")
      assert_refused("|touch #{marker}")
      assert(!File.exist?(marker))
    end
  end

  def test_uri_is_not_a_file
    path = File.expand_path(__FILE__)
    [path, "file://#{path}", "data:,x", "www.example.com"].each do |value|
      assert_refused(value)
    end
  end

  def test_uri_is_not_a_file_named_like_an_address
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        Dir.mkdir("http:")
        File.write("http:/local", "data")
        assert_refused("http://local")
      end
    end
  end

  def test_web_address_is_still_passed_on
    attachments("http://127.0.0.1:9/a").each do |attachment|
      assert_raise(Errno::ENOENT, Errno::ECONNREFUSED) { attachment.to_io }
    end
  end

  def test_inline
    card = Vcard::Vcard.decode("BEGIN:VCARD\nVERSION:3.0\nN:a;b\nPHOTO;ENCODING=b:ZGF0YQ==\nEND:VCARD\n").first
    assert_equal("data", card.photos.first.to_s)
    assert_equal("data", card.photos.first.to_io.read)
  end
end

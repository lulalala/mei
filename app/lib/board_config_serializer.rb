# Serializing board config column.
#
# Any blank inputs will be converted to empty hash
class BoardConfigSerializer
  def self.load(i)
    if i.blank?
      {}
    else
      # The text is edited by admins and stored in the database, so only plain
      # data (and symbols/aliases) may be built from it, never arbitrary objects.
      YAML.safe_load(i, permitted_classes: [Symbol], aliases: true)
    end
  end

  def self.dump(i)
    i = {} if i.blank?

    if i.is_a?(String) # Allow assigning an YAML string as input
      i
    else
      # to_hash: an ActiveSupport::HashWithIndifferentAccess would be dumped
      # with a Ruby class tag, which safe_load rightly refuses to read back.
      YAML.dump(i.respond_to?(:to_hash) ? i.to_hash : i)
    end
  end
end

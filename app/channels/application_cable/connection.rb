# frozen_string_literal: true

module ApplicationCable
  class Connection < ActionCable::Connection::Base
    def connect
      reject_unauthorized_connection
    end
  end
end

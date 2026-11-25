FactoryBot.define do
  factory :post do
    content { "foo" }
    pos { 1 }
    email { "foo@example.com" }
  end
end

# frozen_string_literal: true

# PathResolver 是 Binder 与 Validator 共用的取值语义,单独收口径测试。
RSpec.describe PowerTom::PathResolver do
  def resolve(data, path)
    described_class.resolve(data, path)
  end

  it "点路径 + 下标 + String/Symbol 键混用" do
    data = { "kpis" => [{ name: "a" }, { "name" => "b" }] }
    expect(resolve(data, "kpis[0].name")).to eq("a")
    expect(resolve(data, "kpis[1].name")).to eq("b")
  end

  it "负数下标 → 两层都拒绝,不会静默取尾元素(Ruby arr[-1] 的回绕行为)" do
    # 路径层:段正则只允许 [\d+],a[-1] 直接是非法段
    expect { resolve({ a: [1, 2, 3] }, "a[-1]") }
      .to raise_error(PowerTom::MissingDataError, /invalid path segment/)
    # 取值层:fetch_index 是公开方法,编程式调用负 index 也要报越界
    expect { described_class.fetch_index([1, 2, 3], -1, "a") }
      .to raise_error(PowerTom::MissingDataError, /index \[-1\] is out of bounds/)
  end

  it "越界下标 / 非数组取下标 / 标量取字段 → 都是 MissingDataError" do
    aggregate_failures do
      expect { resolve({ a: [1] }, "a[5]") }.to raise_error(PowerTom::MissingDataError, /out of bounds/)
      expect { resolve({ a: 1 }, "a[0]") }.to raise_error(PowerTom::MissingDataError, /not an array/)
      expect { resolve({ a: 1 }, "a.b") }.to raise_error(PowerTom::MissingDataError, /scalar/)
      expect { resolve({ a: [1] }, "a.b") }.to raise_error(PowerTom::MissingDataError, /on an array/)
      expect { resolve({}, "missing") }.to raise_error(PowerTom::MissingDataError, /no field 'missing'/)
    end
  end
end

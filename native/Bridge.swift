import Foundation

@_cdecl("vox_free") func voxFree(_ output: UnsafeMutablePointer<CChar>) { free(output) }
@_cdecl("vox_request") func voxRequest(_ input: UnsafePointer<CChar>) -> UnsafeMutablePointer<
  CChar
>? {
  guard
    let object = try? JSONSerialization.jsonObject(with: Data(String(cString: input).utf8))
      as? [String: Any]
  else { return nil }
  let call = { Controller.shared.handle(object) }
  return strdup(Thread.isMainThread ? call() : DispatchQueue.main.sync(execute: call))
}

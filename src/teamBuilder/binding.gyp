{
  "targets": [{
    "target_name": "calc_bridge",
    "sources": ["nativeBridge.cpp"],
    "conditions": [["OS=='linux'", {"libraries": ["-ldl"]}]]
  }]
}

# helper
import os
import cv2
import numpy as np
from numpy.lib.stride_tricks import sliding_window_view
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

W_BITS, ACC_BITS = 9, 22
KX = [-1, 0, 1, -2, 0, 2, -1, 0, 1]
KY = [-1, -2, -1, 0, 0, 0, 1, 2, 1]


def pack_weights():
  mask = (1 << W_BITS) - 1
  val = 0
  for r in range(9):
    val |= (KX[r] & mask) << (((r * 2) + 0) * W_BITS)
    val |= (KY[r] & mask) << (((r * 2) + 1) * W_BITS)
  return val


@cocotb.test()
async def sobel_qualitative(dut):
  img_path = os.environ.get("IMG", "py/input.jpg")
  out_path = os.environ.get("OUT", "py/out.jpg")

  img = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
  assert img is not None, f"Failed to read {img_path}"
  h, w = img.shape
  wins = sliding_window_view(img, (3, 3)).reshape(-1, 9).tolist()

  cocotb.start_soon(Clock(dut.clk_i, 10, unit="ns").start())

  # reset
  dut.rstn_i.value = 0
  dut.weight_load_i.value = 0
  dut.s_axis_tvalid_i.value = 0
  dut.m_axis_tready_i.value = 1
  for _ in range(2):
    await RisingEdge(dut.clk_i)
  dut.rstn_i.value = 1

  # load sobel weights
  dut.weight_data_i.value = pack_weights()
  dut.weight_load_i.value = 1
  await RisingEdge(dut.clk_i)
  dut.weight_load_i.value = 0

  # stream continuously, handshakes always high
  dut.s_axis_tvalid_i.value = 1
  out = []
  for win in wins:
    dut.s_axis_tdata_i.value = sum(p << (r * W_BITS) for r, p in enumerate(win))
    await RisingEdge(dut.clk_i)
    if int(dut.m_axis_tvalid_o.value):
      out.append(int(dut.m_axis_tdata_o.value))

  # flush pipeline
  dut.s_axis_tvalid_i.value = 0
  for _ in range(16):
    await RisingEdge(dut.clk_i)
    if int(dut.m_axis_tvalid_o.value):
      out.append(int(dut.m_axis_tdata_o.value))

  # unpack signed 22-bit (Gx, Gy) -> L1 magnitude image
  mask, shift = (1 << ACC_BITS) - 1, 32 - ACC_BITS
  gx = (np.array([v & mask for v in out], dtype=np.int32) << shift) >> shift
  gy = (np.array([(v >> ACC_BITS) & mask for v in out], dtype=np.int32) << shift) >> shift
  mag = np.clip(np.abs(gx) + np.abs(gy), 0, 255).astype(np.uint8).reshape(h - 2, w - 2)
  cv2.imwrite(out_path, mag)
